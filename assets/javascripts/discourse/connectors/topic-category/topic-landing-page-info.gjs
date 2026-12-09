import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

const TopicLandingPageInfo = <template>
  {{#if @outletArgs.topic.landing_page_url}}
    <a
      class="landing-page-url"
      href="/{{@outletArgs.topic.landing_page_url}}"
      rel="noopener noreferrer"
      target="_blank"
      title={{i18n "topic.landing_page.link"}}
    >
      {{dIcon "file-lines"}}
      <span>{{i18n "topic.landing_page.link"}}</span>
    </a>
  {{/if}}
</template>;

export default TopicLandingPageInfo;
