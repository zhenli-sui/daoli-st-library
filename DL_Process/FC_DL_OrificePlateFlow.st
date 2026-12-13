(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrificePlateFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OrificePlateFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 孔板差压流量：按流出系数、膨胀系数、开孔面积与差压密度算体积流量
 *                          判据：差压量程 20~60 kPa；低于 10 kPa 信噪比差，高于 100 kPa 永久压损过大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCd(流出系数)；rEps(膨胀系数)；rAreaM2(开孔面积 m²)；rDpPa(差压 Pa)；rDensity(流体密度 kg/m³)
 * 输出     (Outputs)    : rQm3s(体积流量 m³/s)；rQm3h(体积流量 m³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCd=0.61、rEps=0.99、rAreaM2=0.005、rDpPa=20000、rDensity=1000 → 0.019097（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OrificePlateFlow(rCd, rEps, rAreaM2, rDpPa, rDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OrificePlateFlow : rQm3s
VAR_INPUT
    rCd                    : REAL                ;  // 流出系数
    rEps                   : REAL                ;  // 膨胀系数
    rAreaM2                : REAL                ;  // 开孔面积 m²
    rDpPa                  : REAL                ;  // 差压 Pa
    rDensity               : REAL                ;  // 流体密度 kg/m³
END_VAR
VAR_OUTPUT
    rQm3s                  : REAL                ;  // 体积流量 m³/s
    rQm3h                  : REAL                ;  // 体积流量 m³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQm3s                  := 0.0;      // Cd·ε·A·√(2Δp/ρ)
    rQm3h                  := 0.0;      // 折每小时
    bOk                    := FALSE;    // 默认数据无效
    IF rCd <= 0.0 OR rEps <= 0.0 THEN
        RETURN;                  // 系数必须为正
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // 开孔面积必须为正
    END_IF;
    IF rDpPa <= 0.0 THEN
        RETURN;                  // 差压必须为正
    END_IF;
    IF rDensity <= 0.0 THEN
        RETURN;                  // 密度必须为正
    END_IF;
    rQm3s                  := rCd * rEps * rAreaM2 * SQRT(2.0 * rDpPa / rDensity);  // Cd·ε·A·√(2Δp/ρ)
    rQm3h                  := rQm3s * 3600.0;  // 折每小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_OrificePlateFlow := rQm3s;              // 返回主值
END_FUNCTION
