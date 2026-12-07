(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrimLinePokaYokeCheck
 * 类型 (Type)           : FB（带状态：车型—物料防错比对）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车总装
 * 功能 (Function)       : 总装线防错（poka-yoke）：把车身车型码与工位物料条码的特征位
 *                         做比对。现场做法是给每种物料编一个"适用车型位掩码"，扫码后
 *                         取该物料族的掩码与当前车身车型位做与运算——非零放行，零则
 *                         拦截。三个必须处理的现实问题：① 扫码枪会重发同一码，必须
 *                         去重，否则同一次扫码产生两条记录；② 条码解析失败要单独报，
 *                         不能当"不匹配"——不匹配会引导操作工换件，而实际问题在标签
 *                         污损；③ 拦截必须锁到操作工确认并记录确认人序号，否则
 *                         操作工直接短接旁路。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据车型配置位掩码与物料适用性比对
 *                         的防错通行做法（IATF 16949 防错要求）独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 车型位为 1..15（bit0..bit3）；物料族掩码同宽度。bScanValid
 *                         由条码解析件给出（解析失败为 FALSE），本件不解析字符串。
 *                         bPass 仅在"码有效 且 掩码匹配 且 无锁存"时为 TRUE。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 使能
// [IN   ] bScan        : BOOL ｜ 扫码完成脉冲
// [IN   ] bScanValid   : BOOL ｜ 条码解析有效
// [IN   ] nPartMask    : INT  ｜ 物料适用车型位掩码
// [IN   ] nBodyModelBit: INT  ｜ 当前车身车型位（仅一位为 1）
// [IN   ] bAck         : BOOL ｜ 操作工确认（解除拦截）
// [IN   ] nOperatorId  : INT  ｜ 确认人序号（记入留痕）
// [OUT  ] bPass        : BOOL ｜ 放行
// [OUT  ] bBlocked     : BOOL ｜ 拦截（锁存）
// [OUT  ] bBadCode     : BOOL ｜ 条码无效（与不匹配区分）
// [OUT  ] bDuplicate   : BOOL ｜ 同一码重发
// [OUT  ] nMatchCount  : DINT ｜ 累计匹配次数
// [OUT  ] nBlockCount  : DINT ｜ 累计拦截次数
// [OUT  ] nAckOperator : INT  ｜ 最近一次确认人
// 调用示例 / usage: fbPy(bEnable := TRUE, bScan := bScanDone, bScanValid := bCodeOk,
//   nPartMask := nMask, nBodyModelBit := nModelBit, bAck := bAckBtn, nOperatorId := nOp);
//   IF NOT fbPy.bPass THEN 禁止放行并提示换件 END_IF
// 扫描周期 / scan:  扫码事件驱动；内部仅做沿检测与计数
// 运行环境 / env:   IEC 61131-3 标准 ST；位运算与计数
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_TrimLinePokaYokeCheck
VAR_INPUT
    bEnable       : BOOL;
    bScan         : BOOL;
    bScanValid    : BOOL;
    nPartMask     : INT;
    nBodyModelBit : INT;
    bAck          : BOOL;
    nOperatorId   : INT;
END_VAR
VAR_OUTPUT
    bPass        : BOOL;
    bBlocked     : BOOL;
    bBadCode     : BOOL;
    bDuplicate   : BOOL;
    nMatchCount  : DINT;
    nBlockCount  : DINT;
    nAckOperator : INT;
END_VAR
VAR
    bScanPrev : BOOL;
    bAckPrev  : BOOL;
    nLastMask : INT;
    nLastBit  : INT;
    bSeen     : BOOL;
END_VAR

bDuplicate := FALSE;

IF NOT bEnable THEN
    bPass := FALSE;
    bScanPrev := bScan;
    bAckPrev := bAck;
    RETURN;
END_IF;

// 操作工确认：解除拦截并留痕
IF bAck AND NOT bAckPrev THEN
    bBlocked := FALSE;
    nAckOperator := nOperatorId;
END_IF;

IF bScan AND NOT bScanPrev THEN
    // 同一掩码 + 同一车型位 视为重发，不重复计数
    IF bSeen AND (nPartMask = nLastMask) AND (nBodyModelBit = nLastBit) THEN
        bDuplicate := TRUE;
    ELSE
        bSeen := TRUE;
        nLastMask := nPartMask;
        nLastBit := nBodyModelBit;

        IF NOT bScanValid THEN
            bBadCode := TRUE;      // 解析失败：报标签问题，不引导换件
            bBlocked := TRUE;
            bPass := FALSE;
            nBlockCount := nBlockCount + 1;
        ELSE
            bBadCode := FALSE;
            IF nBodyModelBit <= 0 THEN
                bBlocked := TRUE;  // 车型位未读到，不能放行
                bPass := FALSE;
                nBlockCount := nBlockCount + 1;
            ELSIF (nPartMask AND nBodyModelBit) <> 0 THEN
                bPass := TRUE;
                bBlocked := FALSE;
                nMatchCount := nMatchCount + 1;
            ELSE
                bPass := FALSE;
                bBlocked := TRUE;
                nBlockCount := nBlockCount + 1;
            END_IF;
        END_IF;
    END_IF;
END_IF;

// 锁存期间不放行（确认后才解）
IF bBlocked THEN
    bPass := FALSE;
END_IF;

bScanPrev := bScan;
bAckPrev := bAck;
END_FUNCTION_BLOCK
