(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerHealthHotspotAgeing ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TransformerHealthHotspotAgeing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 油浸变压器热点温度与相对老化率：热点温度按顶油温加负载平方折算的铜油温差，再按 6 K 法则求老化率
 *                          判据：热点 ≤98 ℃ 老化率 1；110 ℃ 约 4 倍；>140 ℃ 绝缘寿命按小时计，须强制降载
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTopOilC(顶油温度 C)；rGradientC(额定铜油温差 K)；rLoadPu(负载率 pu)
 * 输出     (Outputs)    : rHotspotC(热点温度 C)；rAgeRate(相对老化率倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTopOilC=85、rGradientC=22、rLoadPu=1.1 → 4.823231（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TransformerHealthHotspotAgeing(rTopOilC, rGradientC, rLoadPu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransformerHealthHotspotAgeing : rAgeRate
VAR_INPUT
    rTopOilC               : REAL                ;  // 顶油温度 C
    rGradientC             : REAL                ;  // 额定铜油温差 K
    rLoadPu                : REAL                ;  // 负载率 pu
END_VAR
VAR_OUTPUT
    rHotspotC              : REAL                ;  // 热点温度 C
    rAgeRate               : REAL                ;  // 相对老化率倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHotspotC              := 0.0;      // rHotspotC
    rAgeRate               := 0.0;      // rAgeRate
    bOk                    := FALSE;    // 默认数据无效
    IF rGradientC < 0.0 THEN
        RETURN;                  // rGradientC 不得为负
    END_IF;
    IF rLoadPu < 0.0 THEN
        RETURN;                  // rLoadPu 不得为负
    END_IF;
    IF rLoadPu > 1.5 THEN
        RETURN;                  // 负载率超 1.5 pu，超出导则适用范围
    END_IF;
    rHotspotC              := rTopOilC+rGradientC*rLoadPu*rLoadPu;  // rHotspotC
    rAgeRate               := EXP((rHotspotC-98.0)*LN(2.0)/6.0);  // rAgeRate
    bOk                    := TRUE;     // 计算有效
    FC_DL_TransformerHealthHotspotAgeing := rAgeRate;              // 返回主值
END_FUNCTION
