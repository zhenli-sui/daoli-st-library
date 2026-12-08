(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmFirstOutCapture
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   首出报警（first-out）识别。
 *   在四路同时到达的报警时标中挑出最早且有效的一路，
 *   用于事故追忆与联锁根源定位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据报警首出（first-up/first-out）在 SOE 序列中的判定惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 时标为非负整数毫秒/微秒计数；无效路置 bValid=FALSE
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nTs1              : INT ｜ 通道1 时标
// [IN] nTs2              : INT ｜ 通道2 时标
// [IN] nTs3              : INT ｜ 通道3 时标
// [IN] nTs4              : INT ｜ 通道4 时标
// [IN] bV1               : BOOL ｜ 通道1 有效
// [IN] bV2               : BOOL ｜ 通道2 有效
// [IN] bV3               : BOOL ｜ 通道3 有效
// [IN] bV4               : BOOL ｜ 通道4 有效
// [OUT] nFirstTs          : INT ｜ 首出时标
// [OUT] nCount            : INT ｜ 有效通道数
// 计算口径 / formula: 在有效通道中取最小时标；无有效通道返回 -1
// 调用示例 / usage:
//   nIdx := FC_DL_AlarmFirstOutCapture(nT1, nT2, nT3, nT4, TRUE, TRUE, FALSE, FALSE, nTs, nCnt);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmFirstOutCapture : INT
VAR_INPUT
        nTs1 : INT  ;  // 通道1 时标
        nTs2 : INT  ;  // 通道2 时标
        nTs3 : INT  ;  // 通道3 时标
        nTs4 : INT  ;  // 通道4 时标
        bV1  : BOOL ;  // 通道1 有效
        bV2  : BOOL ;  // 通道2 有效
        bV3  : BOOL ;  // 通道3 有效
        bV4  : BOOL ;  // 通道4 有效

END_VAR
VAR_OUTPUT
        nFirstTs : INT ;  // 首出时标
        nCount   : INT ;  // 有效通道数

END_VAR
VAR
        nIdx  : INT ;  // 首出通道号
        nBest : INT ;  // 当前最早时标
END_VAR
        nFirstTs := 0;
        nCount := 0;
        nIdx := 0;
        nBest := 0;
        (* 逐通道登记有效数并取最小，时标相等时保留先到者 *)
        IF bV1 THEN
            nCount := nCount + 1;
            nBest := nTs1;
            nIdx := 1;
        END_IF;
        IF bV2 THEN
            nCount := nCount + 1;
            IF (nIdx = 0) OR (nTs2 < nBest) THEN
                nBest := nTs2;
                nIdx := 2;
            END_IF;
        END_IF;
        IF bV3 THEN
            nCount := nCount + 1;
            IF (nIdx = 0) OR (nTs3 < nBest) THEN
                nBest := nTs3;
                nIdx := 3;
            END_IF;
        END_IF;
        IF bV4 THEN
            nCount := nCount + 1;
            IF (nIdx = 0) OR (nTs4 < nBest) THEN
                nBest := nTs4;
                nIdx := 4;
            END_IF;
        END_IF;
        IF nIdx = 0 THEN
            FC_DL_AlarmFirstOutCapture := -1;
            RETURN;
        END_IF;
        nFirstTs := nBest;
        FC_DL_AlarmFirstOutCapture := nIdx;
END_FUNCTION
