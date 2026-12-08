import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { next } from "@ember/runloop";
import LandingPageGlobal from "../models/landing-page-global";

function jsonError(value) {
  if (!value?.trim()) {
    return null;
  }

  try {
    JSON.parse(value);
    return null;
  } catch (e) {
    return e.message;
  }
}

// Browsers word JSON errors differently and most leave out where the error
// is, so the line comes from the editor's own parse of the document.
function errorLineReporter(report) {
  return ({ cmLanguage, cmView }) => {
    const { syntaxTree } = cmLanguage;

    return cmView.ViewPlugin.fromClass(
      class {
        constructor(view) {
          this.sync(view.state);
        }

        update(update) {
          if (
            update.docChanged ||
            syntaxTree(update.startState) !== syntaxTree(update.state)
          ) {
            this.sync(update.state);
          }
        }

        sync(state) {
          let line = null;

          syntaxTree(state).iterate({
            enter(node) {
              if (line !== null) {
                return false;
              }
              if (node.type.isError) {
                // An error at the end of the input sits on an empty line,
                // which has nothing to underline.
                let errorLine = state.doc.lineAt(node.from);
                while (errorLine.number > 1 && !errorLine.text.trim()) {
                  errorLine = state.doc.line(errorLine.number - 1);
                }
                line = errorLine.number;
              }
            },
          });

          report(line);
        }
      }
    );
  };
}

export default class GlobalAdmin extends Component {
  @tracked global;
  @tracked scripts;
  @tracked jsonHeader;
  @tracked jsonFooter;
  @tracked savingGlobal = false;
  @tracked destroyingGlobal = false;
  @tracked jsonHeaderError;
  @tracked jsonFooterError;
  @tracked resultIcon;
  @tracked jsonHeaderErrorLine;
  @tracked jsonFooterErrorLine;

  headerExtensions = errorLineReporter((line) =>
    this.afterSetup(() => (this.jsonHeaderErrorLine = line))
  );
  footerExtensions = errorLineReporter((line) =>
    this.afterSetup(() => (this.jsonFooterErrorLine = line))
  );

  constructor() {
    super(...arguments);
    this.global = this.args.global;
    this.initializeProps();
  }

  initializeProps() {
    this.scripts = this.global?.scripts;
    this.jsonHeader = JSON.stringify(this.global?.header || undefined, null, 4);
    this.jsonFooter = JSON.stringify(this.global?.footer || undefined, null, 4);
  }

  get jsonHeaderWarnings() {
    return this.warnings(this.jsonHeader, this.jsonHeaderErrorLine);
  }

  get jsonFooterWarnings() {
    return this.warnings(this.jsonFooter, this.jsonFooterErrorLine);
  }

  get updatingGlobal() {
    return this.destroyingGlobal || this.savingGlobal;
  }

  warnings(value, line) {
    const message = jsonError(value);
    return message ? [{ line: line ?? 1, message }] : [];
  }

  // The editor reports while it is being set up, which is too early to
  // change what the template has already read.
  afterSetup(update) {
    next(() => {
      if (!this.isDestroying) {
        update();
      }
    });
  }

  @action
  saveGlobal() {
    this.savingGlobal = true;
    this.jsonHeaderError = null;
    this.jsonFooterError = null;

    let header;
    try {
      header = JSON.parse(this.jsonHeader?.trim() || "null");
    } catch (e) {
      this.jsonHeaderError = e.message;
    }

    let footer;
    try {
      footer = JSON.parse(this.jsonFooter?.trim() || "null");
    } catch (e) {
      this.jsonFooterError = e.message;
    }

    if (this.jsonHeaderError || this.jsonFooterError) {
      this.savingGlobal = false;
      this.resultIcon = "xmark";
      setTimeout(() => (this.resultIcon = null), 10000);
      return;
    }

    const data = {
      global: {
        scripts: this.scripts,
        header,
        footer,
      },
    };

    LandingPageGlobal.save(data)
      .then((result) => {
        if (result.success) {
          this.resultIcon = "check";
          this.global = data.global;
          this.initializeProps();
        } else {
          this.resultIcon = "xmark";
        }
        setTimeout(() => (this.resultIcon = null), 10000);
      })
      .finally(() => (this.savingGlobal = false));
  }

  @action
  destroyGlobal() {
    this.destroyingGlobal = true;

    LandingPageGlobal.destroy()
      .then((result) => {
        if (result.success) {
          this.resultIcon = "check";
          this.global = {};
          this.initializeProps();
        } else {
          this.resultIcon = "xmark";
        }
        setTimeout(() => (this.resultIcon = null), 10000);
      })
      .finally(() => (this.destroyingGlobal = false));
  }
}
