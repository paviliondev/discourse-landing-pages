import { click, visit, waitFor } from "@ember/test-helpers";
import { test } from "qunit";
import {
  codeEditorValue,
  fillInCodeEditor,
} from "discourse/tests/helpers/code-editor-helper";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

const HEADER =
  '.global-editor:has([aria-labelledby="landing-global-header-label"])';
const FOOTER =
  '.global-editor:has([aria-labelledby="landing-global-footer-label"])';

async function visitEditors() {
  await visit("/admin/plugins/discourse-landing-pages/main");
  await click("button.global");
  await waitFor(HEADER);
  await waitFor(FOOTER);
}

acceptance("Global | JSON editor", function (needs) {
  let savedBody;

  needs.user();
  needs.pretender((server, helper) => {
    savedBody = undefined;
    server.put("/landing/global", (request) => {
      savedBody = request.requestBody;
      return helper.response({ success: true });
    });
    server.get("/admin/plugins/discourse-landing-pages.json", () => {
      return helper.response({ name: "name", description: "description" });
    });
    server.get("/landing/page", () => {
      return helper.response({
        pages: [{ id: "page_0", name: "test", path: "test" }],
      });
    });
  });

  test("saves each editor and preserves the text as typed", async function (assert) {
    await visitEditors();
    await fillInCodeEditor(HEADER, '{"links":"top"}');
    await fillInCodeEditor(FOOTER, '{ "links": "bottom" }');
    await click(".page-header .btn-primary");

    const data = new URLSearchParams(savedBody);
    assert.strictEqual(data.get("global[header][links]"), "top");
    assert.strictEqual(data.get("global[footer][links]"), "bottom");
    assert.strictEqual(codeEditorValue(HEADER), '{"links":"top"}');
    assert.strictEqual(codeEditorValue(FOOTER), '{ "links": "bottom" }');
  });

  test("rejects an invalid footer and marks the offending token", async function (assert) {
    await visitEditors();
    await fillInCodeEditor(FOOTER, '{"links": nope}');
    await click(".page-header .btn-primary");

    assert.strictEqual(savedBody, undefined);
    assert.dom(FOOTER + " .validation-error").exists();
    await waitFor(FOOTER + " .cm-lintRange-error", { timeout: 3000 });
    assert.dom(FOOTER + " .cm-lintRange-error").hasText("nope");
    assert.dom(HEADER + " .cm-lintRange").doesNotExist();
  });

  test("rejects non-JSON whitespace around a nonblank header", async function (assert) {
    await visitEditors();
    await fillInCodeEditor(HEADER, '\u00a0{"links":"top"}');
    await click(".page-header .btn-primary");

    assert.strictEqual(savedBody, undefined);
    assert.dom(HEADER + " .validation-error").exists();
    await waitFor(HEADER + " .cm-lintRange-error", { timeout: 3000 });
    assert.dom(HEADER + " .cm-lintRange-error").exists();
  });

  test("saves a whitespace-only header", async function (assert) {
    await visitEditors();
    await fillInCodeEditor(HEADER, "  ");
    await click(".page-header .btn-primary");

    assert.strictEqual(typeof savedBody, "string");
    assert.dom(HEADER + " .validation-error").doesNotExist();
  });
});
