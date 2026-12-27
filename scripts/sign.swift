// The Ed25519 key that signs updates. It is passed on standard input, never as an argument.
//   swift scripts/sign.swift new                 print a new private key
//   swift scripts/sign.swift public  < key       print its public half for app/version.blood
//   swift scripts/sign.swift sign FILE < key     print the signature of FILE
import CryptoKit
import Foundation

func hex(_ data: some DataProtocol) -> String { data.map { String(format: "%02x", $0) }.joined() }

func readKey() -> Curve25519.Signing.PrivateKey {
    let text = (readLine() ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    var bytes = Data()
    var i = text.startIndex
    while let j = text.index(i, offsetBy: 2, limitedBy: text.endIndex), i < j {
        guard let b = UInt8(text[i..<j], radix: 16) else { break }
        bytes.append(b)
        i = j
    }
    guard let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: bytes) else {
        FileHandle.standardError.write(Data("There is no valid signing key.\n".utf8))
        exit(1)
    }
    return key
}

let args = CommandLine.arguments.dropFirst()
switch args.first {
case "new": print(hex(Curve25519.Signing.PrivateKey().rawRepresentation))
case "public": print(hex(readKey().publicKey.rawRepresentation))
case "sign" where args.count == 2:
    let key = readKey()
    let data = try Data(contentsOf: URL(fileURLWithPath: args.last!))
    let signature = try key.signature(for: data)
    guard key.publicKey.isValidSignature(signature, for: data) else { exit(1) }
    print(hex(signature))
default:
    FileHandle.standardError.write(Data("Use new, public or sign FILE.\n".utf8))
    exit(1)
}
