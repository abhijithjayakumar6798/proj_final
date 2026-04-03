"""
Document ingestor — PDF and TXT chunking into Pinecone.
"""

import io
import uuid
import logging
from pypdf import PdfReader
from langchain.text_splitter import RecursiveCharacterTextSplitter

logger = logging.getLogger(__name__)

CHUNK_SIZE    = 500
CHUNK_OVERLAP = 100


class DocumentIngestor:
    def __init__(self, embedding_service, vector_store_service):
        self.embedding_service = embedding_service
        self.vector_store = vector_store_service
        self.splitter = RecursiveCharacterTextSplitter(
            chunk_size=CHUNK_SIZE,
            chunk_overlap=CHUNK_OVERLAP,
            separators=["\n\n", "\n", ". ", " ", ""],
        )

    def _extract_pdf(self, content: bytes) -> str:
        reader = PdfReader(io.BytesIO(content))
        return "\n\n".join(p.extract_text().strip() for p in reader.pages if p.extract_text())

    def _extract_txt(self, content: bytes) -> str:
        return content.decode("utf-8", errors="replace")

    async def ingest(self, content: bytes, filename: str, namespace: str) -> dict:
        text = self._extract_pdf(content) if filename.endswith(".pdf") else self._extract_txt(content)
        if not text.strip():
            return {"error": "Could not extract text from document."}

        chunks = self.splitter.split_text(text)
        documents = [
            {
                "id": f"{namespace}_{filename}_{i}_{uuid.uuid4().hex[:6]}",
                "text": chunk,
                "metadata": {"source": filename, "subject": namespace, "chunk_index": i},
            }
            for i, chunk in enumerate(chunks)
        ]
        await self.vector_store.upsert_documents(documents, namespace)
        return {"message": f"Ingested '{filename}' successfully.", "chunks": len(documents)}