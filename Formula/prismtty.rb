class Prismtty < Formula
  desc "Fast terminal highlighter focused on network devices and Unix administration"
  homepage "https://github.com/inxbit/prismtty"
  license "MIT"

  depends_on "pcre2"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/inxbit/prismtty/releases/download/v1.6.0/prismtty-1.6.0-darwin-aarch64.tar.gz"
      sha256 "ab749a6141b5ec69b1ec0c566480184b53af82463892d969c14e12c6e7f89f21"
    else
      url "https://github.com/inxbit/prismtty/releases/download/v1.6.0/prismtty-1.6.0-darwin-x86_64.tar.gz"
      sha256 "2a633694f86e3e059202805ea56053d4aefcd905102adfbe71ba15da923a0094"
    end
  end

  on_linux do
    if Hardware::CPU.intel?
      url "https://github.com/inxbit/prismtty/releases/download/v1.6.0/prismtty-1.6.0-linux-x86_64.tar.gz"
      sha256 "b3267f4527248b2761d21d98951610a6a9f08b507128f3d4cf6623e0f59add3a"
    else
      odie "Linux ARM release artifacts are not published for PrismTTY 1.6.0"
    end
  end

  def install
    # Another package may already own ct in the prefix (chart-testing and
    # coreos-ct install one). Homebrew's link step fails on such a file and
    # then unlinks this whole formula, prismtty and ptty included, so ct and
    # everything that claims its name stay out of the linked directories.
    ct_taken = ct_owned_elsewhere?
    if ct_taken
      inreplace "completions/_prismtty", "#compdef prismtty ptty ct", "#compdef prismtty ptty"
      inreplace "completions/prismtty.bash", /^ +complete -F _ct .* ct\n/, "    :\n"
      inreplace "completions/prismtty.fish", /^complete -c ct .*\n/, ""
    end

    bin.install "prismtty", "ptty"
    bash_completion.install "completions/prismtty.bash" => "prismtty"
    # bash-completion loads a file on demand by command name; ptty and ct
    # share the prismtty one.
    bash_completion.install_symlink bash_completion/"prismtty" => "ptty"
    fish_completion.install "completions/prismtty.fish"
    # fish loads completions by command name; ptty and ct share prismtty.fish.
    fish_completion.install_symlink fish_completion/"prismtty.fish" => "ptty.fish"
    if ct_taken
      (libexec/"bin").install "ct"
    else
      bin.install "ct"
      bash_completion.install_symlink bash_completion/"prismtty" => "ct"
      fish_completion.install_symlink fish_completion/"prismtty.fish" => "ct.fish"
    end
    zsh_completion.install "completions/_prismtty"
    pkgshare.install "profiles"
  end

  # Whether bin/ct in the Homebrew prefix belongs to something other than this
  # formula. Homebrew unlinks the old keg before an upgrade or a reinstall, so
  # its own link is normally gone by now; the test for it covers the cases
  # where it is not. The answer is about the machine the install runs on: a
  # bottle would carry the answer of the machine that built it.
  def ct_owned_elsewhere?
    target = HOMEBREW_PREFIX/"bin/ct"
    if target.symlink?
      destination = (target.dirname/target.readlink).cleanpath.to_s
      return false if destination.start_with?("#{HOMEBREW_CELLAR}/#{name}/")
    end
    target.stat
    true
  rescue Errno::ENOENT
    # Nothing there, or a dangling link, which the link step replaces.
    false
  rescue SystemCallError
    # Something is there that the install cannot inspect.
    true
  end

  def caveats
    return unless (libexec/"bin/ct").exist?

    <<~EOS
      Another package already provides ct in #{HOMEBREW_PREFIX}/bin, so
      PrismTTY's ct was not linked. prismtty and ptty work as usual.
      To run PrismTTY as ct, put this directory first in your PATH:
        #{opt_libexec}/bin
      or remove the other ct and run:
        brew reinstall #{full_name}
    EOS
  end

  test do
    assert_match "prismtty #{version}", shell_output("#{bin}/prismtty --version")
    assert_match "192.0.2.1", pipe_output("#{bin}/prismtty --profile generic", "192.0.2.1 down\n")
  end
end
