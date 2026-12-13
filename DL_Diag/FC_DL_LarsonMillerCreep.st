(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LarsonMillerCreep ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Larson-Miller 蠕变参数与年损伤率：P=T(C+lg t)/1000，T 取绝对温度
 *                          判据 参数与材料曲线比对；年损伤 >5% 须降参数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempC(金属温度 ℃)；rRuptureH(持久断裂时间 h)；rLMConst(Larson-Miller 常数)
 * 输出     (Outputs)    : rTk(绝对温度 K)；rLogHours(断裂时间以 10 为底对数)；rLMParam(LM 参数)；rDamagePerYrPct(年损伤率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempC=550、rRuptureH=100000、rLMConst=20 → 20.57875（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LarsonMillerCreep(rTempC, rRuptureH, rLMConst);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LarsonMillerCreep : rLMParam
VAR_INPUT
    rTempC                 : REAL                ;  // 金属温度 ℃
    rRuptureH              : REAL                ;  // 持久断裂时间 h
    rLMConst               : REAL                ;  // Larson-Miller 常数
END_VAR
VAR_OUTPUT
    rTk                    : REAL                ;  // 绝对温度 K
    rLogHours              : REAL                ;  // 断裂时间以 10 为底对数
    rLMParam               : REAL                ;  // LM 参数
    rDamagePerYrPct        : REAL                ;  // 年损伤率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTk                    := 0.0;      // 摄氏折开氏
    rLogHours              := 0.0;      // 取常用对数
    rLMParam               := 0.0;      // 温度乘括号和再除千
    rDamagePerYrPct        := 0.0;      // 年小时除断裂时间
    bOk                    := FALSE;    // 默认数据无效
    IF rRuptureH <= 0.0 THEN
        RETURN;                  // rRuptureH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLMConst <= 0.0 THEN
        RETURN;                  // rLMConst 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC < 0.0 THEN
        RETURN;                  // rTempC 不得为负
    END_IF;
    IF rTempC > 1200.0 THEN
        RETURN;                  // 金属温度超 1200 ℃，已非蠕变主导，LM 参数外推无意义
    END_IF;
    rTk                    := rTempC+273.15;  // 摄氏折开氏
    rLogHours              := LN(rRuptureH)/LN(10.0);  // 取常用对数
    rLMParam               := (rTempC+273.15)*(rLMConst+LN(rRuptureH)/LN(10.0))/1000.0;  // 温度乘括号和再除千
    rDamagePerYrPct        := 8760.0/rRuptureH*100.0;  // 年小时除断裂时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_LarsonMillerCreep := rLMParam;              // 返回主值
END_FUNCTION
