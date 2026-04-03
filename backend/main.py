"""
Questify Fused Backend
FastAPI + HuggingFace Embeddings + Pinecone + Groq + Tavily + Firebase Auth
"""

import os
import json
import logging
from typing import Optional, List
from fastapi import FastAPI, UploadFile, File, HTTPException, Form, Depends
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from dotenv import load_dotenv
from groq import Groq

from rag.embedder import EmbeddingService
from rag.vector_store import VectorStoreService
from rag.crag_pipeline import CRAGPipeline
from rag.ingestor import DocumentIngestor
from auth import get_current_user, get_user_id

load_dotenv(override=True)
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Questify API", version="3.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "https://questify-c8a0c.web.app",
        "https://questify-c8a0c.firebaseapp.com",
        "http://localhost:8080",
        "http://localhost:3000",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

embedding_service  = EmbeddingService()
vector_store       = VectorStoreService(embedding_service)
ingestor           = DocumentIngestor(embedding_service, vector_store)
crag_pipeline      = CRAGPipeline(embedding_service, vector_store)
groq_client        = Groq(api_key=os.getenv("GROQ_API_KEY"))

# In-memory document metadata (replace with Firestore for production)
_doc_metadata: dict = {}


# ── Models ─────────────────────────────────────────────────────────────────

class ChatRequest(BaseModel):
    question: str
    subject: str
    chat_history: Optional[List[dict]] = []

class FlashCardRequest(BaseModel):
    subject: str

class QuizRequest(BaseModel):
    subject: str

class PlanRequest(BaseModel):
    question: str  # topic to break down


# ── Endpoints ──────────────────────────────────────────────────────────────

@app.get("/health")
async def health():
    return {"status": "ok", "version": "3.0.0"}


@app.get("/subjects")
async def list_subjects():
    return {"subjects": ["biology", "physics", "maths", "history", "chemistry", "science"]}


@app.get("/documents/{subject}")
async def list_documents(subject: str, user: dict = Depends(get_current_user)):
    key = f"{get_user_id(user)}_{subject}"
    return {"documents": _doc_metadata.get(key, [])}


@app.post("/upload")
async def upload(
    file: UploadFile = File(...),
    subject: str = Form(...),
    user: dict = Depends(get_current_user),
):
    if not file.filename.endswith((".pdf", ".txt")):
        raise HTTPException(400, "Only PDF and TXT files are supported.")
    uid = get_user_id(user)
    namespace = f"{uid}_{subject}"
    content = await file.read()
    result = await ingestor.ingest(content, file.filename, namespace)
    _doc_metadata.setdefault(namespace, [])
    if file.filename not in _doc_metadata[namespace]:
        _doc_metadata[namespace].append(file.filename)
    return result

@app.delete("/documents/{subject}/{filename}")
async def delete_document(subject: str, filename: str, user: dict = Depends(get_current_user)):
    uid = get_user_id(user)
    namespace = f"{uid}_{subject}"
    _doc_metadata.get(namespace, []).remove(filename) if filename in _doc_metadata.get(namespace, []) else None
    return {"message": f"Document '{filename}' removed."}


@app.post("/chat")
async def chat(req: ChatRequest, user: dict = Depends(get_current_user)):
    uid = get_user_id(user)
    namespace = f"{uid}_{req.subject}"
    return await crag_pipeline.query(
        question=req.question,
        namespace=namespace,
        subject=req.subject,
        chat_history=req.chat_history,
    )


@app.post("/plan")
async def plan(req: PlanRequest, user: dict = Depends(get_current_user)):
    """Generate 5 study checkpoints for a topic — from teammate's backend."""
    system = (
        "You are a study project manager for students with ADHD. "
        "Break the topic into exactly 5 small checkpoints (5-10 mins each). "
        "Use active verbs like Find, Draw, List, Explain. "
        "Return ONLY the 5 points, one per line. No introduction or numbering."
    )
    response = groq_client.chat.completions.create(
        model=os.getenv("GROQ_MODEL", "llama-3.1-8b-instant"),
        messages=[
            {"role": "system", "content": system},
            {"role": "user", "content": f"Break down this topic into 5 checkpoints: {req.question}"},
        ],
        max_tokens=300,
        temperature=0.6,
    )
    raw = response.choices[0].message.content.strip()
    steps = [s.strip() for s in raw.split("\n") if s.strip()][:5]
    return {"checkpoints": steps}


@app.post("/flashcards")
async def flashcards(req: FlashCardRequest, user: dict = Depends(get_current_user)):
    uid = get_user_id(user)
    namespace = f"{uid}_{req.subject}"
    docs = await vector_store.similarity_search(f"key concepts in {req.subject}", namespace, top_k=8)
    if not docs:
        raise HTTPException(404, "No documents found. Please upload study material first.")

    context = "\n\n".join(d["text"] for d in docs)
    prompt = (
        f"Based on this study material, generate 8 flash cards.\n"
        f"Return ONLY a JSON array, no markdown:\n"
        f'[{{"question": "...", "answer": "..."}}, ...]\n\n'
        f"Material:\n{context}"
    )
    response = groq_client.chat.completions.create(
        model=os.getenv("GROQ_MODEL", "llama-3.1-8b-instant"),
        messages=[{"role": "user", "content": prompt}],
        max_tokens=1200, temperature=0.5,
    )
    raw = response.choices[0].message.content.strip().replace("```json","").replace("```","").strip()
    try:
        return {"cards": json.loads(raw)}
    except Exception:
        raise HTTPException(500, "Failed to parse flash cards.")


@app.post("/quiz")
async def quiz(req: QuizRequest, user: dict = Depends(get_current_user)):
    uid = get_user_id(user)
    namespace = f"{uid}_{req.subject}"
    docs = await vector_store.similarity_search(f"important facts in {req.subject}", namespace, top_k=8)
    if not docs:
        raise HTTPException(404, "No documents found. Please upload study material first.")

    context = "\n\n".join(d["text"] for d in docs)
    prompt = (
        f"Based on this study material, generate 5 multiple choice questions.\n"
        f"Each must have exactly 4 options and one correct answer.\n"
        f"Return ONLY a JSON array, no markdown:\n"
        f'[{{"question":"...","options":["A","B","C","D"],"correctIndex":0,"explanation":"..."}}]\n\n'
        f"Material:\n{context}"
    )
    response = groq_client.chat.completions.create(
        model=os.getenv("GROQ_MODEL", "llama-3.1-8b-instant"),
        messages=[{"role": "user", "content": prompt}],
        max_tokens=1500, temperature=0.5,
    )
    raw = response.choices[0].message.content.strip().replace("```json","").replace("```","").strip()
    try:
        return {"questions": json.loads(raw)}
    except Exception:
        raise HTTPException(500, "Failed to parse quiz.")


@app.delete("/subjects/{subject}")
async def delete_subject(subject: str, user: dict = Depends(get_current_user)):
    uid = get_user_id(user)
    namespace = f"{uid}_{subject}"
    await vector_store.delete_namespace(namespace)
    _doc_metadata.pop(namespace, None)
    return {"message": f"Subject '{subject}' cleared."}