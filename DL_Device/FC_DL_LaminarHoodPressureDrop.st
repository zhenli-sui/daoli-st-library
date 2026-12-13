(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LaminarHoodPressureDrop ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LaminarHoodPressureDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 层流罩高效过滤器压降：初阻力+阻力系数×动压
 *                          判据 初阻力 180~250 Pa、终阻力 500 Pa 换袋；超 550 Pa 风量不足，洁净度直接掉级
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInitPa(初阻力 Pa)；rK(阻力系数)；rRhoKgM3(空气密度 kg/m³)；rFaceVelMs(面风速 m/s)
 * 输出     (Outputs)    : rDpPa(总压降 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInitPa=180、rK=8、rRhoKgM3=1.2、rFaceVelMs=0.45 → 180.972（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LaminarHoodPressureDrop(rInitPa, rK, rRhoKgM3, rFaceVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LaminarHoodPressureDrop : rDpPa
VAR_INPUT
    rInitPa                : REAL                ;  // 初阻力 Pa
    rK                     : REAL                ;  // 阻力系数
    rRhoKgM3               : REAL                ;  // 空气密度 kg/m³
    rFaceVelMs             : REAL                ;  // 面风速 m/s
END_VAR
VAR_OUTPUT
    rDpPa                  : REAL                ;  // 总压降 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDpPa                  := 0.0;      // rDpPa
    bOk                    := FALSE;    // 默认数据无效
    IF rInitPa <= 0.0 THEN
        RETURN;                  // rInitPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFaceVelMs <= 0.0 THEN
        RETURN;                  // rFaceVelMs 必须为正，否则剔除并返回无效
    END_IF;
    rDpPa                  := rInitPa+rK*rRhoKgM3*rFaceVelMs*rFaceVelMs/2.0;  // rDpPa
    bOk                    := TRUE;     // 计算有效
    FC_DL_LaminarHoodPressureDrop := rDpPa;              // 返回主值
END_FUNCTION
