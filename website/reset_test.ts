import { assertEquals } from "jsr:@std/assert@1";
import { readResetLink, STRINGS } from "./public/reset/reset.js";

const APP = "com.leo.storyni://reset-callback";
const VERIFY = "https://pvpepoqiopmezyinnrwp.supabase.co/auth/v1/verify";

/** The address the email opens, encoded as Supabase's templates do. */
const email = (link: string) => `#link=${encodeURIComponent(link)}`;

Deno.test("the email's link goes on to Supabase, and back here", () => {
  const { state, link } = readResetLink(
    "",
    email(
      `${VERIFY}?token=pkce_ab12&type=recovery&redirect_to=https://storyni.app/reset`,
    ),
  );
  assertEquals(state, "ready");
  assertEquals(
    link,
    `${VERIFY}?token=pkce_ab12&type=recovery&redirect_to=https%3A%2F%2Fstoryni.app%2Freset`,
  );
});

Deno.test("an app from before the page still gets its own address", () => {
  const { link } = readResetLink(
    "",
    email(`${VERIFY}?token=t&type=recovery&redirect_to=${APP}`),
  );
  assertEquals(new URL(link!).searchParams.get("redirect_to"), APP);
});

Deno.test("it goes nowhere but our Supabase, and back only to us", () => {
  for (
    const link of [
      "https://evil.example/auth/v1/verify?token=t&type=recovery",
      "https://pvpepoqiopmezyinnrwp.supabase.co.evil.example/auth/v1/verify?token=t&type=recovery",
      "https://pvpepoqiopmezyinnrwp.supabase.co/auth/v1/authorize?token=t&type=recovery",
      `${VERIFY}?token=t&type=signup`,
      `${VERIFY}?type=recovery`,
      "javascript:alert(1)",
      "",
    ]
  ) {
    assertEquals(readResetLink("", email(link)), {
      state: "failed",
      link: null,
    });
  }
  const { link } = readResetLink(
    "",
    email(`${VERIFY}?token=t&type=recovery&redirect_to=https://evil.example`),
  );
  assertEquals(new URL(link!).searchParams.get("redirect_to"), APP);
});

Deno.test("Supabase's code goes to the app", () => {
  assertEquals(readResetLink("?code=abc", ""), {
    state: "used",
    link: `${APP}?code=abc`,
  });
});

Deno.test("expired and failed links, which the app also explains", () => {
  const expired = "error=access_denied&error_code=otp_expired";
  assertEquals(readResetLink(`?${expired}`, `#${expired}`), {
    state: "expired",
    link: `${APP}?${expired}`,
  });
  assertEquals(readResetLink("?error=server_error", "").state, "failed");
});

Deno.test("the page opened by hand", () => {
  assertEquals(readResetLink("", ""), { state: "empty", link: null });
});

Deno.test("both languages say everything", () => {
  assertEquals(Object.keys(STRINGS.ru), Object.keys(STRINGS.en));
});
