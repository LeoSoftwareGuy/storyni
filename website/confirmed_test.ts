import { assertEquals } from "jsr:@std/assert@1";
import { isPhone, pickLanguage } from "./public/links.js";
import { readLink, STRINGS } from "./public/confirmed/confirmed.js";

const APP = "com.leo.storyni://login-callback";

Deno.test("a confirmed link hands its code to the app", () => {
  assertEquals(readLink("?code=abc-123", ""), {
    state: "confirmed",
    link: `${APP}?code=abc-123`,
  });
});

Deno.test("an expired link, in the query and the fragment", () => {
  const error =
    "error=access_denied&error_code=otp_expired&error_description=Email+link+is+invalid+or+has+expired";
  assertEquals(readLink(`?${error}`, `#${error}&sb=`), {
    state: "expired",
    link: `${APP}?${error}`,
  });
  assertEquals(readLink("", `#${error}`).state, "expired");
});

Deno.test("another error isn't called expired", () => {
  assertEquals(readLink("?error=server_error", "").state, "failed");
});

Deno.test("an error wins over a code", () => {
  assertEquals(readLink("?code=a&error=server_error", "").state, "failed");
});

Deno.test("the first link of an email change", () => {
  const { state, link } = readLink("", "#message=Confirmation+link+accepted");
  assertEquals([state, link], ["halfway", null]);
});

Deno.test("session tokens and unknown parameters never reach the app", () => {
  assertEquals(readLink("", "#access_token=t&refresh_token=r"), {
    state: "confirmed",
    link: null,
  });
  assertEquals(readLink("?code=a&next=evil", "").link, `${APP}?code=a`);
});

Deno.test("the page opened by hand confirms nothing", () => {
  assertEquals(readLink("", ""), { state: "empty", link: null });
});

Deno.test("phones, tablets and computers", () => {
  assertEquals(isPhone("Mozilla/5.0 (iPhone; CPU iPhone OS 19_0)", 5), true);
  assertEquals(isPhone("Mozilla/5.0 (Linux; Android 16)", 5), true);
  assertEquals(isPhone("Mozilla/5.0 (Macintosh; Intel Mac OS X)", 5), true);
  assertEquals(isPhone("Mozilla/5.0 (Macintosh; Intel Mac OS X)", 0), false);
  assertEquals(isPhone("Mozilla/5.0 (Windows NT 10.0)", 10), false);
});

Deno.test("the browser's first language we have, else English", () => {
  assertEquals(pickLanguage(["ru-RU", "en"]), "ru");
  assertEquals(pickLanguage(["et-EE", "ru", "en"]), "ru");
  assertEquals(pickLanguage(["en-GB", "ru"]), "en");
  assertEquals(pickLanguage(["et"]), "en");
});

Deno.test("both languages say everything", () => {
  assertEquals(Object.keys(STRINGS.ru), Object.keys(STRINGS.en));
});
