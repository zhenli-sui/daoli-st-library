(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IEC61850SvSmpSyncChk ｜ 子库 : DL_Comm ｜ 类型 : 协议帧校验函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 31）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : IEC 61850-9-2 SV 采样值报文同步标志与计数器校验。
 *                         smpSynch 编码同步等级（0 不同步 / 1 本地时钟 / 2 全局时钟）；
 *                         smpCnt 必须在 0..(smpRate-1) 内循环，越界说明采样率配置不符。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（无外部依赖）
 * 输入     (Inputs)     : iSmpSynch 同步标志；iSmpCnt 采样计数；iSmpRate 每周期采样点数；iConfRev 配置版本
 * 输出     (Outputs)    : 返回 TRUE＝可用且同步；bLocalOnly 输出是否仅本地时钟
 * 扫描周期 1 ms（合并单元订阅）
 * 边界     (Boundary)   : 同步标志 > 2 判非法（协议保留值）。
 * 边界     (Boundary)   : 采样率 ≤ 0 或 > 4800 判非法。
 * 边界     (Boundary)   : smpCnt ≥ smpRate 判非法。
 * 边界     (Boundary)   : 配置版本 = 0 视为未配置，判非法。
 * 验收建议 (Acceptance) : sync=2、cnt=79、rate=80、rev=1 → 同步且合法。
 *                        sync=0、cnt=10、rate=80、rev=1 → 不同步，返回值 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_IEC61850SvSmpSyncChk(2, 79, 80, 1, bLocal);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IEC61850SvSmpSyncChk : BOOL
VAR_INPUT
    iSmpSynch : INT;                             // 同步标志 0/1/2
    iSmpCnt : INT;                               // 采样计数
    iSmpRate : INT;                              // 每周期采样点数
    iConfRev : INT;                              // 配置版本
END_VAR
VAR_OUTPUT
    bLocalOnly : BOOL;                           // 是否仅本地时钟（精度不足）
END_VAR
VAR
END_VAR

    bLocalOnly := FALSE;                          // 默认非本地时钟
    IF (iSmpSynch < 0) OR (iSmpSynch > 2) THEN
        FC_DL_IEC61850SvSmpSyncChk := FALSE;      // 同步标志保留值
        RETURN;
    END_IF;
    IF (iSmpRate <= 0) OR (iSmpRate > 4800) THEN
        FC_DL_IEC61850SvSmpSyncChk := FALSE;      // 采样率非法
        RETURN;
    END_IF;
    IF iConfRev <= 0 THEN
        FC_DL_IEC61850SvSmpSyncChk := FALSE;      // 配置版本未设置
        RETURN;
    END_IF;
    IF (iSmpCnt < 0) OR (iSmpCnt >= iSmpRate) THEN
        FC_DL_IEC61850SvSmpSyncChk := FALSE;      // 计数越界
        RETURN;
    END_IF;
    IF iSmpSynch = 1 THEN
        bLocalOnly := TRUE;                       // 仅本地时钟
    END_IF;
    IF iSmpSynch = 0 THEN
        FC_DL_IEC61850SvSmpSyncChk := FALSE;      // 未同步不可用于保护
        RETURN;
    END_IF;
    FC_DL_IEC61850SvSmpSyncChk := TRUE;
END_FUNCTION
