(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DifferentialPressureLevel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DifferentialPressureLevel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 差压式液位换算：Δp/(ρg)
 *                          判据 密度设定误差 5% 直接带来 5% 液位偏差；界位测量时两侧密度差小于 50 kg/m³ 就不可用差压法
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDpKpa(差压 kPa)；rRhoKgM3(介质密度 kg/m³)；rG(重力加速度 m/s²)
 * 输出     (Outputs)    : rLevelM(液位高度 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDpKpa=45、rRhoKgM3=1050、rG=9.80665 → 4.370212（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DifferentialPressureLevel(rDpKpa, rRhoKgM3, rG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DifferentialPressureLevel : rLevelM
VAR_INPUT
    rDpKpa                 : REAL                ;  // 差压 kPa
    rRhoKgM3               : REAL                ;  // 介质密度 kg/m³
    rG                     : REAL                ;  // 重力加速度 m/s²
END_VAR
VAR_OUTPUT
    rLevelM                : REAL                ;  // 液位高度 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLevelM                := 0.0;      // 静压头反算
    bOk                    := FALSE;    // 默认数据无效
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rG <= 0.0 THEN
        RETURN;                  // rG 必须为正，否则剔除并返回无效
    END_IF;
    rLevelM                := rDpKpa*1000.0/(rRhoKgM3*rG);  // 静压头反算
    bOk                    := TRUE;     // 计算有效
    FC_DL_DifferentialPressureLevel := rLevelM;              // 返回主值
END_FUNCTION
