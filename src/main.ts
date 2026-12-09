import { addTodo, loadTodos, saveTodos, type Todo } from "./todos";

const form = document.querySelector<HTMLFormElement>("#todo-form")!;
const input = document.querySelector<HTMLInputElement>("#todo-input")!;
const list = document.querySelector<HTMLUListElement>("#todo-list")!;

let todos: Todo[] = loadTodos(localStorage);

function render(): void {
  list.replaceChildren(
    ...todos.map((todo) => {
      const li = document.createElement("li");
      li.textContent = todo.title;
      return li;
    }),
  );
}

form.addEventListener("submit", (event) => {
  event.preventDefault();
  const next = addTodo(todos, input.value, Date.now(), crypto.randomUUID());
  if (next !== todos) {
    todos = next;
    saveTodos(localStorage, todos);
    render();
  }
  input.value = "";
  input.focus();
});

render();
