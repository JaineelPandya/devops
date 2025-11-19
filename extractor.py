import json
import os
import re
from difflib import get_close_matches
from typing import List, Dict, Any

class SkillExtractor:
    def __init__(self, skills_file: str = None):
        """Initialize the SkillExtractor with skills data.
        
        Args:
            skills_file: Path to the skills JSON file. Defaults to 'skills.json' in the same directory.
        """
        if skills_file is None:
            skills_file = os.path.join(os.path.dirname(__file__), 'skills.json')
        
        self.skills = self._load_skills(skills_file)
        self.skill_names = list(self.skills.keys())
    
    def _load_skills(self, file_path: str) -> Dict[str, List[str]]:
        """Load skills from a JSON file.
        
        Args:
            file_path: Path to the skills JSON file.
            
        Returns:
            Dictionary mapping skill names to their aliases.
        """
        try:
            with open(file_path, 'r', encoding='utf-8') as f:
                return json.load(f)
        except Exception as e:
            print(f"Error loading skills file: {e}")
            return {}
    
    def _normalize_text(self, text: str) -> str:
        """Normalize text for better matching.
        
        Args:
            text: Input text to normalize.
            
        Returns:
            Normalized text in lowercase with special characters removed.
        """
        # Convert to lowercase and remove special characters
        text = text.lower()
        text = re.sub(r'[^a-z0-9\s]', ' ', text)
        # Replace multiple spaces with single space
        text = re.sub(r'\s+', ' ', text).strip()
        return text
    
    def _find_matches(self, tokens: List[str]) -> List[Dict[str, Any]]:
        """Find matching skills for a list of tokens.
        
        Args:
            tokens: List of tokens to match against skills.
            
        Returns:
            List of matched skills with their details.
        """
        matches = []
        matched = set()
        
        # Exact matches first
        for token in tokens:
            for skill, aliases in self.skills.items():
                if skill in matched:
                    continue
                
                # Check against main skill name and all aliases
                all_skill_forms = [skill.lower()] + [a.lower() for a in aliases]
                if token in all_skill_forms:
                    matches.append({
                        "skill": skill,
                        "match": token,
                        "confidence": 1.0
                    })
                    matched.add(skill)
        
        # Fuzzy matches for remaining tokens
        for token in tokens:
            if len(token) < 3:  # Skip very short tokens
                continue
                
            # Find close matches in skill names
            close_matches = get_close_matches(
                token, 
                [s for s in self.skill_names if s not in matched],
                n=1,
                cutoff=0.8
            )
            
            if close_matches:
                skill = close_matches[0]
                matches.append({
                    "skill": skill,
                    "match": token,
                    "confidence": 0.8  # Default confidence for fuzzy matches
                })
                matched.add(skill)
        
        return matches
    
    def extract_skills(self, text: str) -> List[Dict[str, Any]]:
        """Extract skills from the given text.
        
        Args:
            text: Input text to extract skills from.
            
        Returns:
            List of dictionaries containing matched skills and their details.
        """
        if not text.strip():
            return []
        
        # Normalize and tokenize the text
        normalized = self._normalize_text(text)
        tokens = normalized.split()
        
        # Find matches
        matches = self._find_matches(tokens)
        
        # Deduplicate and sort by confidence (highest first)
        unique_matches = {}
        for match in matches:
            skill = match["skill"]
            if skill not in unique_matches or match["confidence"] > unique_matches[skill]["confidence"]:
                unique_matches[skill] = match
        
        return sorted(unique_matches.values(), key=lambda x: -x["confidence"])
