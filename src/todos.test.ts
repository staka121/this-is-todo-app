import { describe, expect, it } from "vitest";
import { addTodo, loadTodos, normalizeTitle, saveTodos, STORAGE_KEY, type Todo } from "./todos";

function memoryStorage(initial: Record<string, string> = {}) {
  const data = new Map(Object.entries(initial));
  return {
    getItem: (k: string) => data.get(k) ?? null,
    setItem: (k: string, v: string) => void data.set(k, v),
  };
}

describe("normalizeTitle", () => {
  it("前後の空白を取り除く", () => expect(normalizeTitle("  牛乳を買う ")).toBe("牛乳を買う"));
  it("空・空白だけは null", () => {
    expect(normalizeTitle("")).toBeNull();
    expect(normalizeTitle("   ")).toBeNull();
  });
});

describe("addTodo", () => {
  it("末尾に追加する", () => {
    const a = addTodo([], "A", 1, "1");
    const b = addTodo(a, "B", 2, "2");
    expect(b.map((t) => t.title)).toEqual(["A", "B"]);
  });
  it("空なら同じ配列を返す", () => {
    const todos: Todo[] = [];
    expect(addTodo(todos, "  ", 1, "1")).toBe(todos);
  });
});

describe("load/save", () => {
  it("保存したものを同じ順で読み戻す", () => {
    const s = memoryStorage();
    const todos = addTodo(addTodo([], "A", 1, "1"), "B", 2, "2");
    saveTodos(s, todos);
    expect(loadTodos(s)).toEqual(todos);
  });
  it("未保存なら空", () => expect(loadTodos(memoryStorage())).toEqual([]));
  it("壊れたデータは空として扱う", () => {
    expect(loadTodos(memoryStorage({ [STORAGE_KEY]: "{oops" }))).toEqual([]);
    expect(loadTodos(memoryStorage({ [STORAGE_KEY]: '[{"id":1}]' }))).toEqual([]);
  });
});
