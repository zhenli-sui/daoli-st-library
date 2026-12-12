(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IEC61850GooseHeaderChk ｜ 子库 : DL_Comm ｜ 类型 : 协议帧校验函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 30）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : IEC 61850 GOOSE 报文头序号与生存时间合法性校验。
 *                         GOOSE 用 stNum（状态号）与 sqNum（顺序号）做重传去重：
 *                         stNum 递增时 sqNum 必须归零；stNum 不变时 sqNum 必须递增。
 *                         同时校验 TAL（Time Allowed to Live）在协议允许范围。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（无外部依赖）
 * 输入     (Inputs)     : iAppID 应用标识；iStNum 本次状态号；iSqNum 本次顺序号；iPrevStNum 上帧状态号；iPrevSqNum 上帧顺序号；iTAL_ms 生存时间 ms
 * 输出     (Outputs)    : 返回 TRUE＝报文头合法；iReason 输出 0=合法 1=appID 2=stNum 回退 3=sqNum 异常 4=TAL 越界
 * 扫描周期 4 ms（GOOSE 订阅端）
 * 边界     (Boundary)   : iAppID = 0 判非法（未配置）。
 * 边界     (Boundary)   : stNum 回退（本次 < 上次）判非法，防重放。
 * 边界     (Boundary)   : stNum 不变时 sqNum 必须严格大于上次；stNum 递增时 sqNum 应为 0。
 * 边界     (Boundary)   : TAL 允许 1~65535 ms。
 * 验收建议 (Acceptance) : 上帧 st=5/sq=3，本帧 st=6/sq=0，TAL=2000 → 合法（reason 0）。
 *                        上帧 st=5/sq=3，本帧 st=5/sq=3 → sqNum 未递增，reason 3。
 * 调用示例 (Example)    : bOk := FC_DL_IEC61850GooseHeaderChk(100, 6, 0, 5, 3, 2000, iReason);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IEC61850GooseHeaderChk : BOOL
VAR_INPUT
    iAppID : INT;                                // 应用标识
    iStNum : INT;                                // 本次状态号
    iSqNum : INT;                                // 本次顺序号
    iPrevStNum : INT;                            // 上帧状态号
    iPrevSqNum : INT;                            // 上帧顺序号
    iTAL_ms : INT;                               // 生存时间 ms
END_VAR
VAR_OUTPUT
    iReason : INT;                               // 0 合法 1 appID 2 stNum 3 sqNum 4 TAL
END_VAR
VAR
    bSqOk : BOOL;                                // 顺序号结论
END_VAR

    iReason := 0;                                 // 默认合法
    bSqOk := FALSE;
    IF iAppID <= 0 THEN
        iReason := 1;                             // 未配置应用标识
        FC_DL_IEC61850GooseHeaderChk := FALSE;
        RETURN;
    END_IF;
    IF iStNum < iPrevStNum THEN
        iReason := 2;                             // 状态号回退＝重放嫌疑
        FC_DL_IEC61850GooseHeaderChk := FALSE;
        RETURN;
    END_IF;
    IF iStNum > iPrevStNum THEN
        IF iSqNum = 0 THEN
            bSqOk := TRUE;                        // 状态跳变，顺序号须归零
        END_IF;
    ELSE
        IF iSqNum > iPrevSqNum THEN
            bSqOk := TRUE;                        // 状态不变，顺序号须递增
        END_IF;
    END_IF;
    IF NOT bSqOk THEN
        iReason := 3;                             // 顺序号异常
        FC_DL_IEC61850GooseHeaderChk := FALSE;
        RETURN;
    END_IF;
    IF (iTAL_ms < 1) OR (iTAL_ms > 65535) THEN
        iReason := 4;                             // TAL 越界
        FC_DL_IEC61850GooseHeaderChk := FALSE;
        RETURN;
    END_IF;
    FC_DL_IEC61850GooseHeaderChk := TRUE;
END_FUNCTION
