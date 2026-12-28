class Llmrunner < Formula
  desc "Local OpenAI-compatible GGUF model server for macOS"
  homepage "https://github.com/gleis/LLMRunner"
  url "https://github.com/gleis/LLMRunner/archive/920773828e0d0d68f7d42c7a4f020b91199bf24a.tar.gz"
  version "0.1.0"
  sha256 "b0bd8e8350f9ad04e5a5b073cd605994ab94a28c74b0d5f5b06108152f47bfc5"
  license "MIT"

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on :macos
  depends_on macos: :sonoma

  resource "llama" do
    url "https://github.com/ggml-org/llama.cpp/archive/abbbdd18b31d80db7ced78bf03ee8814ba532f87.tar.gz"
    sha256 "a2b593e0892db06b742cc9ac0c047425ff8c72329362c29ed43a21a61021e15b"
  end

  def install
    resource("llama").stage do
      system "cmake", "-S", ".", "-B", "build", "-DCMAKE_BUILD_TYPE=Release",
             "-DCMAKE_INSTALL_PREFIX=#{libexec}", "-DCMAKE_OSX_DEPLOYMENT_TARGET=14.0",
             "-DGGML_NATIVE=OFF", "-DLLAMA_OPENSSL=OFF", "-DLLAMA_BUILD_TESTS=OFF", "-DLLAMA_BUILD_EXAMPLES=OFF",
             "-DLLAMA_BUILD_SERVER=ON"
      system "cmake", "--build", "build", "--parallel"
      system "cmake", "--install", "build"
    end
    system "install_name_tool", "-add_rpath", "@executable_path/../lib", libexec/"bin/llama-server"
    Dir[libexec/"lib/*.dylib"].each do |library|
      next if File.symlink?(library)

      system "install_name_tool", "-add_rpath", "@loader_path", library
    end
    ENV["PKG_CONFIG_PATH"] = "#{libexec}/lib/pkgconfig"
    ENV["LLMRUNNER_LIBRARY_PATH"] = "#{opt_libexec}/lib"
    system "swift", "build", "--configuration", "release", "--disable-sandbox"
    bin.install ".build/release/llmrunner" => "llmrunner-bin"
    (bin/"llmrunner").write <<~SH
      #!/bin/bash
      export PATH="#{opt_libexec}/bin:$PATH"
      exec "#{opt_bin}/llmrunner-bin" "$@"
    SH
  end

  test do
    assert_match "llmrunner", shell_output("#{bin}/llmrunner help")
  end
end
