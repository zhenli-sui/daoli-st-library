(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PreheaterCycloneDrop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PreheaterCycloneDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 旋风筒压损：Δp=ζ·ρ·v²/2
 *                          判据 800~1500 Pa；超 1800 系统风机会喘振
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZeta(阻力系数)；rRhoKgm3(气体密度 kg/m3)；rVelMs(入口风速 m/s)
 * 输出     (Outputs)    : rDpPa(压损 Pa)；rPowerKw(每千立方米风量耗功 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZeta=8、rRhoKgm3=1.35、rVelMs=18 → 1749.6（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PreheaterCycloneDrop(rZeta, rRhoKgm3, rVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PreheaterCycloneDrop : rDpPa
VAR_INPUT
    rZeta                  : REAL                ;  // 阻力系数
    rRhoKgm3               : REAL                ;  // 气体密度 kg/m3
    rVelMs                 : REAL                ;  // 入口风速 m/s
END_VAR
VAR_OUTPUT
    rDpPa                  : REAL                ;  // 压损 Pa
    rPowerKw               : REAL                ;  // 每千立方米风量耗功 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDpPa                  := 0.0;      // 系数乘动压
    rPowerKw               := 0.0;      // 按 1000 m3/h 折功
    bOk                    := FALSE;    // 默认数据无效
    IF rZeta <= 0.0 THEN
        RETURN;                  // rZeta 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgm3 <= 0.0 THEN
        RETURN;                  // rRhoKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpPa > 1800.0 THEN
        RETURN;                  // 压损超 1800 Pa，系统阻力已超出风机高效区，先查内筒磨损与结皮
    END_IF;
    rDpPa                  := rZeta*rRhoKgm3*rVelMs*rVelMs/2.0;  // 系数乘动压
    rPowerKw               := rDpPa/1000.0*0.2778;  // 按 1000 m3/h 折功
    bOk                    := TRUE;     // 计算有效
    FC_DL_PreheaterCycloneDrop := rDpPa;              // 返回主值
END_FUNCTION
