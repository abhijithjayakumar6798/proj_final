import os
import logging
from typing import List, Dict, Any, Optional
from groq import Groq
from dotenv import load_dotenv

load_dotenv()
logger = logging.getLogger(__name__)

GROQ_MODEL = os.getenv("GROQ_MODEL", "llama-3.1-8b-instant")

class CRAGPipeline:
    def __init__(self, embedding_service, vector_store_service):
        self.embedding_service = embedding_service
        self.vector_store = vector_store_service
        self.client = Groq(api_key=os.getenv("GROQ_API_KEY"))
        
        # Web Search Fallback
        tavily_key = os.getenv("TAVILY_API_KEY")
        if tavily_key:
            from tavily import TavilyClient
            self.tavily = TavilyClient(api_key=tavily_key)
        else:
            self.tavily = None

    def _call_groq(self, prompt: str, system: str, max_tokens: int = 1024) -> str:
        messages = [
            {"role": "system", "content": system},
            {"role": "user", "content": prompt}
        ]
        response = self.client.chat.completions.create(
            model=GROQ_MODEL, messages=messages, max_tokens=max_tokens, temperature=0.5
        )
        return response.choices[0].message.content.strip()

    async def _retrieve(self, query: str, namespace: str) -> List[Dict]:
        # Connects to your Pinecone logic
        return await self.vector_store.similarity_search(query, namespace, top_k=5)

    def _grade_docs(self, question: str, docs: List[Dict], subject: str) -> List[Dict]:
        """Filters out non-subject documents (e.g., ignores coding if subject is Maths)."""
        system = (
            f"You are a strict {subject} teacher. Does this text help answer a {subject} "
            "question? Answer ONLY 'yes' or 'no' for the whole block."
        )
        relevant = []
        for d in docs:
            ans = self._call_groq(f"Q: {question}\nText: {d['text']}", system, max_tokens=5)
            if "yes" in ans.lower():
                relevant.append(d)
        return relevant

    def _rewrite_query(self, question: str, chat_history: List[dict], subject: str) -> str:
        history = "\n".join([f"{m['role']}: {m['content']}" for m in chat_history[-3:]])
        system = f"You are a {subject} tutor. Rewrite the user's last message into a specific {subject} search query."
        prompt = f"History:\n{history}\n\nUser: {question}\n\nSearch Query:"
        return self._call_groq(prompt, system, max_tokens=50)

    def _system_prompt(self, subject: str) -> str:
        return (
            f"You are a chill study buddy for {subject}. The student has ADHD—keep it snappy.\n"
            "RULES:\n"
            f"- If they just say 'Hi/Heey', just say 'Yo! Ready for some {subject}?'\n"
            f"- Use ELI5 (Explain Like I'm 5) analogies for {subject}.\n"
            "- Use **bolding** for keywords. No long paragraphs. No emojis.\n"
            "- No robotic phrases ('Certainly', 'I hope this helps')."
        )

    async def query(self, question: str, namespace: str, subject: str, chat_history: List[dict] = None) -> dict:
        chat_history = chat_history or []
        
        # 1. Try Retrieval
        docs = await self._retrieve(question, namespace)
        relevant = self._grade_docs(question, docs, subject)

        # 2. If fail, Rewrite & Retry
        if not relevant:
            rewritten = self._rewrite_query(question, chat_history, subject)
            docs = await self._retrieve(rewritten, namespace)
            relevant = self._grade_docs(rewritten, docs, subject)

        # 3. Generate Response
        context = "\n---\n".join([d['text'] for d in relevant]) if relevant else "No context found."
        prompt = f"Context:\n{context}\n\nChat History:\n{chat_history}\n\nQuestion: {question}"
        
        answer = self._call_groq(prompt, self._system_prompt(subject))
        return {"answer": answer, "mode": "rag" if relevant else "general", "subject": subject}