"""
Pinecone vector store — per-user namespacing.
"""

import os
import logging
from typing import List, Dict, Any
from pinecone import Pinecone, ServerlessSpec
from dotenv import load_dotenv

load_dotenv()
logger = logging.getLogger(__name__)


class VectorStoreService:
    def __init__(self, embedding_service):
        self.embedding_service = embedding_service
        self.index_name = os.getenv("PINECONE_INDEX_NAME", "questify-index")
        pc = Pinecone(api_key=os.getenv("PINECONE_API_KEY"))
        existing = [i.name for i in pc.list_indexes()]
        if self.index_name not in existing:
            pc.create_index(
                name=self.index_name,
                dimension=embedding_service.dimension,
                metric="cosine",
                spec=ServerlessSpec(cloud="aws", region="us-east-1"),
            )
        self.index = pc.Index(self.index_name)
        logger.info(f"Connected to Pinecone index: {self.index_name}")

    async def upsert_documents(self, documents: List[Dict[str, Any]], namespace: str):
        texts = [d["text"] for d in documents]
        embeddings = self.embedding_service.embed_documents(texts)
        vectors = []
        for i, (emb, doc) in enumerate(zip(embeddings, documents)):
            meta = {**doc["metadata"], "text": doc["text"]}
            vectors.append({"id": doc["id"], "values": emb, "metadata": meta})
        self.index.upsert(vectors=vectors, namespace=namespace)

    async def similarity_search(self, query: str, namespace: str, top_k: int = 6) -> List[Dict]:
        qemb = self.embedding_service.embed_query(query)
        results = self.index.query(vector=qemb, top_k=top_k, namespace=namespace, include_metadata=True)
        return [
            {"text": m.metadata.get("text",""), "score": m.score,
             "source": m.metadata.get("source","Unknown"), "metadata": m.metadata}
            for m in results.matches
        ]

    async def delete_namespace(self, namespace: str):
        self.index.delete(delete_all=True, namespace=namespace)