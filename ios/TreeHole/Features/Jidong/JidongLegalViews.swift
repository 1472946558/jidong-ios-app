import SwiftUI

enum JidongLegalDocument: String, Identifiable {
    case agreement
    case privacy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .agreement:
            return "用户协议"
        case .privacy:
            return "隐私政策"
        }
    }

    var subtitle: String {
        switch self {
        case .agreement:
            return "请在使用悸动前认真阅读本协议，了解账号使用、内容发布、互动行为、会员服务与违规处理规则。"
        case .privacy:
            return "请在使用悸动前认真阅读本政策，了解我们如何收集、使用、存储和保护你的个人信息。"
        }
    }

    var version: String { "v1.0" }

    var effectiveDate: String { "2026年05月18日" }

    var updatedDate: String { "2026年05月18日" }

    var notice: String {
        switch self {
        case .agreement:
            return "如果你不同意本协议的任何内容，请立即停止注册、登录或使用悸动提供的相关服务。"
        case .privacy:
            return "如果你不同意本政策的任何内容，请立即停止使用悸动，并不要提交你的个人信息。"
        }
    }

    var sections: [(title: String, items: [String])] {
        switch self {
        case .agreement:
            return [
                (
                    "一、协议适用范围",
                    [
                        "本协议适用于你注册、登录、浏览、发布、互动、购买会员及使用悸动相关功能的全部过程。",
                        "当你点击同意、完成注册、实际登录或继续使用本 App，即视为你已经阅读并接受本协议全部条款。"
                    ]
                ),
                (
                    "二、服务说明",
                    [
                        "悸动是一款围绕匿名表达、悸动互动、公开求助、陌生人私信和会员推荐构建的轻社交产品。",
                        "平台会持续优化功能、界面、推荐机制和会员权益，相关调整会在合理范围内逐步生效。"
                    ]
                ),
                (
                    "三、账号注册与安全",
                    [
                        "你应确保注册、登录及资料填写时提供的信息真实、合法、有效，并对账号下的全部操作结果承担责任。",
                        "你应妥善保管登录凭证，不得出借、出租、出售、转让账号，也不得冒用他人身份进行注册或登录。",
                        "如发现账号被盗用、异常登录或其他安全风险，你应及时通过产品内反馈入口联系我们。"
                    ]
                ),
                (
                    "四、内容发布与互动规范",
                    [
                        "你发布的悸动内容、求助、评论、私信、头像、昵称及其他内容，不得违反法律法规、公序良俗或平台规则。",
                        "禁止发布色情低俗、暴力血腥、歧视攻击、诈骗引流、侵权盗用、恶意骚扰、虚假信息或其他违规内容。",
                        "你理解并同意，平台有权基于审核、举报、风控及合规要求，对相关内容采取删除、折叠、限制展示、限制互动、封禁账号等措施。"
                    ]
                ),
                (
                    "五、会员服务说明",
                    [
                        "会员服务用于解锁更多推荐、私信能力、分身能力及其他增值权益，具体内容以会员购买页展示为准。",
                        "会员权益可能因功能迭代而调整；如涉及重大变化，平台会通过适当方式向你说明。"
                    ]
                ),
                (
                    "六、知识产权与使用限制",
                    [
                        "悸动 App 的界面设计、图形标识、交互结构、程序代码及平台运营内容，均受相关法律保护。",
                        "未经书面许可，你不得对本 App 进行反向工程、恶意抓取、批量复制、外挂干预、自动化滥用或其他破坏平台正常运行的行为。"
                    ]
                ),
                (
                    "七、责任限制与服务变更",
                    [
                        "因网络故障、不可抗力、系统维护、第三方服务异常等原因导致服务短时中断时，平台会尽力恢复，但不对由此造成的间接损失承担责任。",
                        "如你违反本协议或相关法律法规，平台有权暂停、中止或终止向你提供全部或部分服务。"
                    ]
                ),
                (
                    "八、联系我们",
                    [
                        "如你对本协议有疑问、意见或建议，可通过 App 内“反馈/建议”入口提交。",
                        "联系邮箱：jhkr297@163.com",
                        "工作时间：09:00 - 20:00"
                    ]
                )
            ]
        case .privacy:
            return [
                (
                    "一、适用范围",
                    [
                        "本隐私政策适用于你通过悸动进行注册、登录、完善资料、浏览内容、发布动态、私信交流、使用会员能力等全部过程。"
                    ]
                ),
                (
                    "二、信息收集",
                    [
                        "设备信息：为保证 App 的正常运行，我们可能收集设备型号、操作系统版本、设备标识、网络状态等必要信息，用于适配设备并保障稳定性。",
                        "你主动提供的信息：你在注册、登录、完善资料、倾诉、求助、发布内容、反馈建议时填写的手机号、昵称、头像、年龄、性别、城市、文本内容、图片等信息。",
                        "偏好与使用记录：为了记住你的筛选条件、常用设置、消息状态和互动偏好，平台会保存必要的本地或服务端偏好信息。",
                        "定位信息：当你使用附近推荐、同城匹配等功能时，平台可能在获得授权后读取位置信息。"
                    ]
                ),
                (
                    "三、信息使用",
                    [
                        "用于保障 App 正常运行、进行技术维护和故障排查，提升性能与稳定性。",
                        "用于完善你的交互体验，例如展示同城内容、推荐更合适的互动对象、保存消息状态和内容偏好。",
                        "用于账号安全、风控审核、举报处理、违规治理和会员服务支持。"
                    ]
                ),
                (
                    "四、信息共享",
                    [
                        "未经你的明确授权，平台不会将你的个人信息出售、出租或随意共享给第三方。",
                        "当法律法规、司法机关或行政机关依法要求提供信息时，我们会在合法范围内提供必要信息，并尽最大努力保护其安全性与保密性。"
                    ]
                ),
                (
                    "五、信息存储与保护",
                    [
                        "我们会通过加密传输、权限控制、日志审计等技术与管理措施，防止信息在传输或存储过程中被泄露、篡改或丢失。",
                        "仅授权必要人员在职责范围内接触你的信息，并要求其履行保密义务。",
                        "发生信息安全事件时，我们会及时采取处置措施，并依据相关规定履行告知和报告义务。"
                    ]
                ),
                (
                    "六、你的权利",
                    [
                        "你可以查看和修改自己在 App 内填写的昵称、头像、年龄、城市等资料信息。",
                        "你可以删除已发布的部分内容，也可以通过产品内入口提交反馈、申请注销账户或寻求隐私相关帮助。",
                        "在法律法规允许的范围内，你可以对信息处理提出异议或撤回部分授权。"
                    ]
                ),
                (
                    "七、政策更新",
                    [
                        "本隐私政策可能因法律法规变化、产品功能调整或服务升级而更新。",
                        "如本政策发生重大变更，我们会在 App 内通过适当方式向你告知变更内容及生效日期。"
                    ]
                ),
                (
                    "八、联系我们",
                    [
                        "如你对本隐私政策有疑问、意见或建议，可通过 App 内“反馈/建议”入口联系我们。",
                        "联系邮箱：jhkr297@163.com",
                        "工作时间：09:00 - 20:00"
                    ]
                )
            ]
        }
    }
}

struct JidongLegalDocumentScreen: View {
    @Environment(\.dismiss) private var dismiss

    let document: JidongLegalDocument
    var showsDismissButton = false

    var body: some View {
        content
    }

    private var content: some View {
        ZStack {
            TreeHoleBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(document.title)
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.black.opacity(0.88))

                            Text(document.subtitle)
                                .font(.system(.subheadline, design: .rounded).weight(.medium))
                                .foregroundStyle(Color.black.opacity(0.68))
                                .lineSpacing(4)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            policyMetaRow(title: "适用产品", value: "悸动")
                            policyMetaRow(title: "版本", value: document.version)
                            policyMetaRow(title: "生效日期", value: document.effectiveDate)
                            policyMetaRow(title: "最近更新", value: document.updatedDate)
                        }
                        .padding(16)
                        .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                        Text(document.notice)
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(Color.black.opacity(0.86))
                            .lineSpacing(6)

                        ForEach(Array(document.sections.enumerated()), id: \.offset) { _, section in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(section.title)
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                    .foregroundStyle(Color.black.opacity(0.88))

                                ForEach(section.items, id: \.self) { item in
                                    Text(item)
                                        .font(.system(.body, design: .rounded))
                                        .foregroundStyle(Color.black.opacity(0.82))
                                        .lineSpacing(5)
                                }
                            }
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.96))
                }
                .padding(.top, 6)
                .padding(.bottom, 20)
            }
        }
        .navigationTitle(document.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if showsDismissButton {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.black.opacity(0.84))
                    }
                }
            }
        }
        .textSelection(.enabled)
    }

    private func policyMetaRow(title: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(Color.black.opacity(0.58))
                .frame(width: 72, alignment: .leading)

            Text(value)
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(Color.black.opacity(0.82))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
