import {FC, useEffect, useState} from "react";
import {WordPart, WordPartStatus} from "../types/WordPart.ts";
import WordPartDetail from "./WordPartDetail.tsx";

interface WordPartsViewProps {
  levelId: string;
}

// Whole class names, so Tailwind finds them when it scans this file.
const statusClasses = {
  mastered: "bg-green-500 text-white",
  needs_work: "bg-red-500 text-white",
  none: "hover:bg-gray-200",
};

const WordPartsList: FC<WordPartsViewProps> = ({levelId}) => {
  const [wordParts, setWordParts] = useState<WordPart[]>([]);
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [error, setError] = useState<string | null>(null);
  const selectedWordPart = wordParts.find((wordPart) => wordPart.id === selectedId);

  useEffect(() => {
    let ignore = false;
    // load word parts from http://localhost:3000/phonics_levels/:id/word_parts
    fetch(`/phonics_levels/${levelId}/word_parts`)
      .then((response) => {
        if (!response.ok) throw new Error(`HTTP ${response.status}`);
        return response.json();
      })
      .then((data) => {
        if (!ignore) setWordParts(data as WordPart[]);
      })
      .catch((error) => {
        console.error("Error fetching word parts", error);
      });
    return () => {
      ignore = true;
    };
  }, [levelId]);

  const handleWordPartClick = (wordPartId: number) => {
    setSelectedId(wordPartId);
    setError(null);
  }

  const updateStatus = async (status: WordPartStatus) => {
    if (!selectedWordPart) return;
    const {id, status: previousStatus} = selectedWordPart;
    const setStatus = (newStatus: WordPartStatus | null) => {
      setWordParts((parts) => parts.map((part) => (part.id === id ? {...part, status: newStatus} : part)));
    };

    setStatus(status);
    setError(null);
    try {
      const response = await fetch(`/word_parts/${id}`, {
        method: "PATCH",
        headers: {"Content-Type": "application/json"},
        body: JSON.stringify({word_part: {status}}),
      });
      if (!response.ok) throw new Error(`HTTP ${response.status}`);
    } catch {
      setStatus(previousStatus);
      setError("Could not save. Please try again.");
    }
  }

  const handleNeedsWork = () => updateStatus("needs_work");

  const handleMastered = () => updateStatus("mastered");

  return (
    <div className="my-4">
      <h2 className="text-xl mb-4">Word Parts</h2>
      {wordParts.map((wordPart) => (
        <button key={wordPart.id} type="button"
                className={`mr-2 mb-2 px-2 py-1 border rounded cursor-pointer ${statusClasses[wordPart.status ?? "none"]}`}
                onClick={() => handleWordPartClick(wordPart.id)}>{wordPart.label}</button>
      ))}
      <hr/>
      {error && <p role="alert" className="mt-4 text-red-600">{error}</p>}
      {selectedWordPart &&
        <WordPartDetail wordPart={selectedWordPart} onNeedsWork={handleNeedsWork} onMastered={handleMastered}/>}
    </div>
  );
};

export default WordPartsList;
