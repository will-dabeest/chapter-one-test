import {afterEach, describe, expect, it, vi} from "vitest";
import WordPartsList from "./WordPartsList.tsx";
import {act, cleanup, fireEvent, render, screen} from "@testing-library/react";
import {WordPart} from "../types/WordPart.ts";

const wordParts: WordPart[] = [
    {id: 1, label: "ab", position: 0, status: null},
    {id: 2, label: "cd", position: 1, status: "needs_work"},
];

/** Stubs fetch: loading the level returns `wordParts`, and each PATCH returns the next of `patchResponses`. */
const stubFetch = (...patchResponses: Response[]) => {
    const fetchMock = vi.fn((_url: string, init?: RequestInit) =>
        Promise.resolve(init?.method === "PATCH" ? patchResponses.shift()! : Response.json(wordParts)));
    vi.stubGlobal("fetch", fetchMock);
    return fetchMock;
};

describe("WordPartsList", () => {
    afterEach(() => {
        cleanup();
        vi.unstubAllGlobals();
    });

    it("colours a part by the status it was loaded with", async () => {
        stubFetch();

        render(<WordPartsList levelId="1"/>);
        const part = await screen.findByRole("button", {name: "cd"});

        expect(part.className).toContain("bg-red-500");
        expect(part.className).not.toContain("hover:bg-gray-200");
    });

    it.each([
        ["Got it!", "mastered", "bg-green-500"],
        ["Needs work", "needs_work", "bg-red-500"],
    ])("colours a part and saves it when %s is clicked", async (buttonName, status, colourClass) => {
        const fetchMock = stubFetch(Response.json({}));

        render(<WordPartsList levelId="1"/>);
        const part = await screen.findByRole("button", {name: "ab"});
        fireEvent.click(part);
        fireEvent.click(screen.getByRole("button", {name: buttonName}));

        expect(part.className).toContain(colourClass);
        expect(fetchMock).toHaveBeenCalledWith("/word_parts/1", expect.objectContaining({
            method: "PATCH",
            body: JSON.stringify({word_part: {status}}),
        }));

        await act(async () => {});
        expect(part.className).toContain(colourClass);
        expect(screen.queryByRole("alert")).toBeNull();
    });

    it("puts the previous colour back and shows an error when a save fails", async () => {
        stubFetch(Response.json({}), Response.json({errors: {status: ["is not included in the list"]}}, {status: 422}));

        render(<WordPartsList levelId="1"/>);
        const part = await screen.findByRole("button", {name: "ab"});
        fireEvent.click(part);
        fireEvent.click(screen.getByRole("button", {name: "Got it!"}));
        fireEvent.click(screen.getByRole("button", {name: "Needs work"}));

        expect(await screen.findByRole("alert")).toBeTruthy();
        expect(part.className).toContain("bg-green-500");

        fireEvent.click(screen.getByRole("button", {name: "cd"}));
        expect(screen.queryByRole("alert")).toBeNull();
    });
});
