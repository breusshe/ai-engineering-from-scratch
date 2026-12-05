import os

import anthropic
from dotenv import load_dotenv

# Read ANTHROPIC_API_KEY from the .env file in the repository root. With no
# arguments, load_dotenv() searches this script's folder and each folder above it.
load_dotenv()

client = anthropic.Anthropic()

MODEL = os.environ.get("LLM_MODEL", "claude-sonnet-5")

response = client.messages.create(
    model=MODEL,
    max_tokens=256,
    messages=[{"role": "user", "content": "What is a neural network in one sentence?"}]
)

print(response.content[0].text)
