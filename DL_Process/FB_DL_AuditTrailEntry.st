(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AuditTrailEntry
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（审计追踪）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；过程与楼宇；单位由调用方统一（工程量、%、s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_AuditTrailEntry
VAR_INPUT
    bWriteCmd     : BOOL;   // 写审计记录（上升沿触发）
    iEventCode    : DINT;   // 事件码
    sUserId       : STRING[32];   // 操作用户 ID
    sDescription  : STRING[64];   // 事件描述
    bUserValid    : BOOL;   // 用户身份是否已验证
    bRequireSign  : BOOL;   // 是否要求电子签名
    bSigned       : BOOL;   // 电子签名是否已提供
END_VAR
VAR_OUTPUT
    bAccepted     : BOOL;   // 记录是否被接受
    iRejectCode   : DINT;   // 拒绝码（0=无，1=身份未验证，2=缺签名，3=字段超长）
    iSeqNo        : DINT;   // 记录序号（单调递增）
    bPrevWrite    : BOOL;   // 上周期写命令（边沿检测用）
END_VAR
VAR
    bRise         : BOOL;   // 上升沿
    rLen          : REAL;   // 描述长度（仅用于比较，不参与运算）
END_VAR
    bAccepted := FALSE;
    iRejectCode := 0;
    // 上升沿检测
    bRise := bWriteCmd AND (NOT bPrevWrite);
    bPrevWrite := bWriteCmd;
    IF bRise THEN
        // 身份未验证拒绝
        IF NOT bUserValid THEN
            iRejectCode := 1;
        ELSIF bRequireSign AND (NOT bSigned) THEN
            // 需要签名但未提供
            iRejectCode := 2;
        ELSIF LEN(sUserId) = 0 OR LEN(sDescription) = 0 THEN
            // 必填字段为空
            iRejectCode := 3;
        ELSE
            // 接受并递增序号
            iSeqNo := iSeqNo + 1;
            bAccepted := TRUE;
        END_IF;
    END_IF;
END_FUNCTION_BLOCK
