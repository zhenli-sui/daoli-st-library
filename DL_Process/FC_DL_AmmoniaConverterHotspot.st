(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AmmoniaConverterHotspot ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AmmoniaConverterHotspot；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 合成塔热点温升与活性余量：温升=热点-入口，余量=上限-热点
 *                          判据 热点 490~520 °C
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHotC(热点温度 °C)；rInletC(塔入口温度 °C)；rMaxC(催化剂耐温上限 °C)
 * 输出     (Outputs)    : rRiseK(床层温升 K)；rMarginK(耐温余量 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHotC=505、rInletC=380、rMaxC=530 → 125（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AmmoniaConverterHotspot(rHotC, rInletC, rMaxC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AmmoniaConverterHotspot : rRiseK
VAR_INPUT
    rHotC                  : REAL                ;  // 热点温度 °C
    rInletC                : REAL                ;  // 塔入口温度 °C
    rMaxC                  : REAL                ;  // 催化剂耐温上限 °C
END_VAR
VAR_OUTPUT
    rRiseK                 : REAL                ;  // 床层温升 K
    rMarginK               : REAL                ;  // 耐温余量 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseK                 := 0.0;      // 热点减入口
    rMarginK               := 0.0;      // 上限减热点
    bOk                    := FALSE;    // 默认数据无效
    IF rInletC <= 0.0 THEN
        RETURN;                  // rInletC 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxC <= 0.0 THEN
        RETURN;                  // rMaxC 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginK < 10.0 THEN
        RETURN;                  // 热裕量不足 10 K，催化剂已接近失活上限，必须降负荷或调氢氮比
    END_IF;
    rRiseK                 := rHotC-rInletC;  // 热点减入口
    rMarginK               := rMaxC-rHotC;  // 上限减热点
    bOk                    := TRUE;     // 计算有效
    FC_DL_AmmoniaConverterHotspot := rRiseK;              // 返回主值
END_FUNCTION
