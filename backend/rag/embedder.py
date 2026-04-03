"""
Embedding service for Questify.
Uses HuggingFace Inference API in production (no heavy local model).
Falls back to local sentence-transformers if available.
"""

import os
import logging
import numpy as np
from dotenv import load_dotenv

load_dotenv()
logger = logging.getLogger(__name__)

class EmbeddingService:
    def __init__(self):
        hf_key = os.getenv("HF_API_KEY")

        if hf_key:
            from huggingface_hub import InferenceClient
            # Pointing to the new supported router endpoint
            # Requires huggingface-hub >= 0.20.0
            self.client = InferenceClient(
                token=hf_key,
                base_url="https://router.huggingface.co/hf-inference"
            )
            self.dimension = 768
            self._mode = "api"
            self.model_id = "sentence-transformers/paraphrase-multilingual-mpnet-base-v2"
            logger.info(f"Embeddings: HuggingFace Inference API ({self.dimension}-dim)")
        else:
            try:
                from sentence_transformers import SentenceTransformer
                # Note: local fallback is 384-dim, may cause Pinecone mismatch if index is 768
                self.model = SentenceTransformer(
                    "sentence-transformers/all-MiniLM-L6-v2"
                )
                self.dimension = 384
                self._mode = "local"
                logger.info(f"Embeddings: local sentence-transformers ({self.dimension}-dim)")
            except ImportError:
                raise RuntimeError(
                    "No embedding method available. "
                    "Set HF_API_KEY environment variable for production."
                )

    def embed_query(self, text: str) -> list:
        """
        Embeds a single string into a list of floats.
        """
        if not text.strip():
            return [0.0] * self.dimension

        if self._mode == "local":
            return self.model.encode(
                [text], normalize_embeddings=True
            )[0].tolist()

        try:
            # Call the feature-extraction task
            # Using only the model_id since base_url is set in __init__
            result = self.client.feature_extraction(
                text,
                model=self.model_id
            )
            
            embedding = np.array(result)

            # API may return [batch, tokens, dims] or [batch, dims] or just [dims]
            # We need to ensure it's a flat list of 768 floats
            if embedding.ndim == 3:  # (1, seq_len, 768)
                embedding = embedding[0].mean(axis=0)
            elif embedding.ndim == 2: # (1, 768)
                embedding = embedding[0]
            # if ndim == 1, it's already (768,)

            return embedding.tolist()

        except Exception as e:
            logger.error(f"HuggingFace API Error: {e}")
            # Fallback to zero-vector or raise to prevent corrupting Pinecone logic
            raise RuntimeError(f"Failed to fetch embeddings from HF: {e}")

    def embed_documents(self, texts: list) -> list:
        """
        Embeds a list of strings.
        """
        return [self.embed_query(t) for t in texts]