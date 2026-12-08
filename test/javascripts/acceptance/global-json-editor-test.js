import { click, find, settled, visit, waitFor } from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

const EDITOR = ".global-editor .codemirror-editor";

async function setDocument(value) {
  await waitFor(`${EDITOR} .cm-editor`);
  const view = find(EDITOR).codemirrorView;
  view.dispatch({
    changes: { from: 0, to: view.state.doc.length, insert: value },
  });
  await settled();
}

acceptance("Global | JSON editor", function (needs) {
  needs.user();
  needs.pretender((server, helper) => {
    server.get("/admin/plugins/discourse-landing-pages.json", () => {
      return helper.response({ name: "name", description: "description" });
    });
    server.get("/landing/page", () => {
      return helper.response({
        pages: [{ id: "page_0", name: "test", path: "test" }],
      });
    });
  });

  test("Loads the code editor", async function (assert) {
    await visit("/admin/plugins/discourse-landing-pages/main");
    await click("button.global");
    await waitFor(`${EDITOR} .cm-editor`);

    assert.dom(`${EDITOR} .cm-editor`).exists({ count: 2 });
  });

  test("Highlights a JSON syntax error", async function (assert) {
    await visit("/admin/plugins/discourse-landing-pages/main");
    await click("button.global");
    await setDocument("invalidjson");
    await waitFor(`${EDITOR} .cm-lintRange-warning`);

    assert.dom(`${EDITOR} .cm-lintRange-warning`).hasText("invalidjson");
  });

  test("Clears the highlight once the JSON is valid", async function (assert) {
    await visit("/admin/plugins/discourse-landing-pages/main");
    await click("button.global");
    await setDocument("invalidjson");
    await waitFor(`${EDITOR} .cm-lintRange-warning`);
    await setDocument('{"valid":true}');

    assert.dom(`${EDITOR} .cm-lintRange-warning`).doesNotExist();
  });

  test("Wraps a long line of JSON code", async function (assert) {
    await visit("/admin/plugins/discourse-landing-pages/main");
    await click("button.global");
    await waitFor(`${EDITOR} .cm-editor`);

    assert.dom(`${EDITOR} .cm-content`).hasClass("cm-lineWrapping");
  });
});
