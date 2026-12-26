import Foundation
import Testing
@testable import AppleTunelCore

@Suite("TLS ClientHello")
struct TLSClientHelloTests {
    @Test("finds SNI in a captured discord.com ClientHello")
    func findsDiscordSNI() throws {
        let hello = try ClientHelloFixture.discord()
        let parsed = try TLSClientHello.parse(hello)
        #expect(parsed.serverName == "discord.com")
        #expect(parsed.sniHostOffset > 0)
        #expect(parsed.sniHostLength == "discord.com".utf8.count)
        let host = hello[parsed.sniHostOffset..<(parsed.sniHostOffset + parsed.sniHostLength)]
        #expect(String(decoding: host, as: UTF8.self) == "discord.com")
    }

    @Test("rejects a non-handshake record")
    func rejectsNonHandshake() {
        let data = Data([0x17, 0x03, 0x03, 0x00, 0x01, 0x00])
        #expect(throws: TLSClientHello.ParseError.notHandshake) {
            try TLSClientHello.parse(data)
        }
    }
}

enum ClientHelloFixture {
    static func discord() throws -> Data {
        let hex = """
        16030105e7010005e30303b27c03caab87c08aec56e45f8d28f6f80a07a19bb6ab72462b0cccb5bc12956720fc8a72728643d83584f8db3b2005120aeab1362f4b6c963e5b486dc0ef8b84660022130213031301c02cc030c02bc02fcca9cca8c024c028c023c027009f009e006b006701000578ff0100010000000010000e00000b646973636f72642e636f6d000b00020100000a0012001011ec001d0017001e0018001901000101002300000016000000170000000d0036003409050906090404030503060308070808081a081b081c0809080a080b080408050806040105010601030303010302040205020602002b00050403040303002d00020101003304ea04e811ec04c06c229aa67479a0ccc69760a20ec48f72a954e78653e5fc2d810a9b47644186ab77cba47845cc19e7931c71148118c885dd9c3f6d06aea1ac03723087a21c24c226a63aea3e688631f9c37e0876562da49c0fda6c26d12b08a17ba70145b62ba293309d190a76ecd48838485d31d22298b50b5a863abd0a71e06a975f85560271a557db3859d97d0bda11ef445614775310fb7daca27324f02f4ddb975210380782b192628ffcd4bb2a630497884c998384d8757daf5836b3d102c6600e4f86cf7ca87e6f9cc42e71013c5709f01c7a3172a32bf51c239bc91641bf06257a514b5b023a7ee0a95445f4b92b0970fcac4dbfaa3bb7188cafa8854bf1baa136773b9a83eab91dd9e215d3bc0291a84772e03e40e45d34e54816a26e0f8824d4594629b13b6518cab73123c57bac3e959880309df8da00ad2028578a45316c7487a2adf4c0133b32238fe0128de97378f9cc3f617527fb884ccb08ed291342f4cc82070350c61158e1292ad54edb603695329cc2380630037988d887a0b55f61245f5ff98c666273f07a0af58531886a4015ea73c9aa0cdc38409c334bdc829a634baf65d5b03930a54b9078e2260df9420d168203e3d32341517ad5039d96eb675f0c83c10883a6c768c0f1142367ccd4b3633b785f9b4ba5c3d6a0de908f7d40a42f96cc8de43b11694b9ff9460869b402f55feaa513d773ae7527ac6a75a41a021e35b68621f190bb8a3f6477706a8ba11b248ee59c1eb400aad080867e2ba2bdc561b623cee5f227e9d44427194939048ad959a528ecbebb859e06b9a554964225a9ced905077f202eccebc7380838a40c12263b59941b6d9a199e581b4eb8b76b87996b455158364a2da05a3229a5155a4744850311b320a2a2167200b3475f8171ca8b321e012ebb0ba59fd17b09f085b02c91f0d28efa5476ea156a3e43c8664c26f1c2bf612110f4d083b1310bbb672b9da90d04229206005ee339b603e346fbccc0308abe6a47a5550684cc14706346c018220f2833b9a487ad4f4b207ca30f68c568412838b098506660430390bf03d86026010c9fa034321542b89960987713124756ed92615927196f1245f010244199796ebac34c260690dc8e4678618cfc0139282529ba2e023aa7f9a81de21549c15c6ec7b78a55b78b58113b046836de30416cc8138bc15e9c15c8492a4f6ee4607fd80db4969c7a5391d932cf84ba46860b6e1426147365941663229da9516806555d0576d6e1b3e0ba41593cb60e608f1f178fa8cc73eed9b602b72c5da9b775f57a87485e44b81df413b907cb2acea99f6e44b3cea19630172e558b421726551c270066c9039e9377ec9b4756967e92f41f33f64ba5238c75416f57d632c1045836a233098054a34a875746518836592939aaf0489f54d89fa4431827aa326b696b8c9839ec507274869cd86b13f9664718236a9ea13ee6d88c37862c4185b2a6877009969faad16ba6c82de7e92825fc368b09acde19cd18e51ae6528ae17960da4aa66cd8c24356150f787f3ba7606ee031f1f17c4f44af37e26984514daf3737aac94153875914a25f5cdc24dde75e28933e29530304990a751a4d0d03a55aa6c57ab153e2566697097744abf5eb1669a29779b733998964676836382747e5255d5ecc1a9030ab1c3f05d4a6a0acde3fd5fa8c70b55021d1a64659473a8af7135371e3f6028ea4a4b302001d0020bec678b9ee00a752e88a9e57eee0727e67263c59c7cd6c1c94c0a6c5a963f754
        """
        return try Data(hexString: hex)
    }
}

extension Data {
    init(hexString: String) throws {
        let cleaned = hexString.replacingOccurrences(of: "\n", with: "")
        guard cleaned.count.isMultiple(of: 2) else {
            throw HexError.oddLength
        }
        var data = Data()
        data.reserveCapacity(cleaned.count / 2)
        var index = cleaned.startIndex
        while index < cleaned.endIndex {
            let next = cleaned.index(index, offsetBy: 2)
            guard let byte = UInt8(cleaned[index..<next], radix: 16) else {
                throw HexError.invalid
            }
            data.append(byte)
            index = next
        }
        self = data
    }

    enum HexError: Error {
        case oddLength
        case invalid
    }
}
