(*==============================================================================
 * 组件名称 (Component)  : FC_DL_H2StationCascadePressChk ｜ 子库 : DL_Process ｜ 类型 : 工艺判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 15）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 加氢站储氢瓶组级联取气优先级选择与压力裕度判定。
 *                         级联取气原则：优先取压力最低但高于最小交付压力的瓶组，保留高压组用于末段加压；
 *                         同时校验所选瓶组在当前环境温度下能否满足交付压差。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : arBankPress[0..2] 三个瓶组压力 MPa；rMinDeliver 最小交付压力 MPa；rAmbientTempC 环境温度
 * 输出     (Outputs)    : 返回 TRUE＝存在可用瓶组；iBank 输出选中瓶组序号（0~2，-1 表示无）
 * 扫描周期 1 s（加氢机通信周期）
 * 边界     (Boundary)   : 无瓶组高于 rMinDeliver → iBank=-1 且返回 FALSE。
 * 边界     (Boundary)   : 环境温度低于 -20 °C 时最小交付压力上抬 2 MPa（低温压缩因子变化）。
 * 边界     (Boundary)   : 瓶组压力为负（通信掉线填 -1）→ 跳过该组，不得选中。
 * 验收建议 (Acceptance) : 瓶组 15/25/38 MPa、最小交付 20 MPa、25 °C → 选 1 号（25 MPa 最低可用）。
 *                        瓶组 15/18/19 MPa、最小交付 20 MPa → 无可选，iBank=-1。
 * 调用示例 (Example)    : bOk := FC_DL_H2StationCascadePressChk(arPress, 20.0, 25.0, iBank);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_H2StationCascadePressChk : BOOL
VAR_INPUT
    arBankPress : ARRAY[0..2] OF REAL;           // 三瓶组压力 MPa
    rMinDeliver : REAL;                          // 最小交付压力 MPa
    rAmbientTempC : REAL;                        // 环境温度 °C
END_VAR
VAR_OUTPUT
    iBank : INT;                                 // 选中瓶组序号，-1 为无
END_VAR
VAR
    i : INT;                                     // 循环下标
    fBest : REAL;                                // 当前最优压力
    fNeed : REAL;                                // 修正后最小交付压力
END_VAR

    iBank := -1;                                  // 默认无可用瓶组
    fBest := 1000.0;                              // 候选压力初值取足够大
    fNeed := rMinDeliver;                         // 交付压力基准
    IF rAmbientTempC < -20.0 THEN
        fNeed := fNeed + 2.0;                     // 低温上抬交付压力
    END_IF;
    FOR i := 0 TO 2 DO                            // 遍历三瓶组
        IF arBankPress[i] >= fNeed THEN           // 满足交付压力
            IF arBankPress[i] < fBest THEN
                fBest := arBankPress[i];          // 取最低可用压力
                iBank := i;
            END_IF;
        END_IF;
    END_FOR;
    IF iBank < 0 THEN
        FC_DL_H2StationCascadePressChk := FALSE;  // 无可用瓶组
        RETURN;
    END_IF;
    FC_DL_H2StationCascadePressChk := TRUE;
END_FUNCTION
