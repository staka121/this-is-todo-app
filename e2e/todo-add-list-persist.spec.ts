// 受け入れテスト: 最初の決定「TODO を追加でき、一覧で見られ、再読み込みしても消えない」
// /decide で人と合意して固定した。自走中に書き換えてはならない（goals/<ID>/check.sh がハッシュで検知する）。
import { test, expect, type Page } from "@playwright/test";

const input = (page: Page) => page.getByLabel("新しい TODO");
const addButton = (page: Page) => page.getByRole("button", { name: "追加" });
const items = (page: Page) => page.getByRole("list").getByRole("listitem");

async function addTodo(page: Page, text: string) {
  await input(page).fill(text);
  await addButton(page).click();
}

test.beforeEach(async ({ page }) => {
  await page.goto("/");
});

test("入力して追加すると、一覧に表示される", async ({ page }) => {
  await addTodo(page, "牛乳を買う");
  await expect(items(page)).toHaveText(["牛乳を買う"]);
});

test("複数追加すると、追加した順に並ぶ", async ({ page }) => {
  await addTodo(page, "牛乳を買う");
  await addTodo(page, "本を返す");
  await addTodo(page, "部屋を掃除する");
  await expect(items(page)).toHaveText(["牛乳を買う", "本を返す", "部屋を掃除する"]);
});

test("再読み込みしても、同じ順で残っている", async ({ page }) => {
  await addTodo(page, "牛乳を買う");
  await addTodo(page, "本を返す");
  await addTodo(page, "部屋を掃除する");
  await page.reload();
  await expect(items(page)).toHaveText(["牛乳を買う", "本を返す", "部屋を掃除する"]);
});

test("空、または空白だけの入力では追加されない", async ({ page }) => {
  await addTodo(page, "");
  await addTodo(page, "   ");
  await expect(items(page)).toHaveCount(0);
  await addTodo(page, "牛乳を買う");
  await expect(items(page)).toHaveText(["牛乳を買う"]);
});

test("追加すると、入力欄が空になる", async ({ page }) => {
  await addTodo(page, "牛乳を買う");
  await expect(input(page)).toHaveValue("");
});
