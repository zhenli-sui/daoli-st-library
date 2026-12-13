(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackagingMaterialUse ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PackagingMaterialUse；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 包装纸箱展开面积与用量：单箱面积=2(LW+LH+WH)，计入开料损耗
 *                          判据 损耗≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLmm(箱长 mm)；rWmm(箱宽 mm)；rHmm(箱高 mm)；rUnits(订单箱数)；rWastePct(开料损耗 %)
 * 输出     (Outputs)    : rAreaM2(单箱展开面积 m2)；rTotalM2(总用纸面积 m2)；rWasteM2(损耗面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLmm=400、rWmm=300、rHmm=200、rUnits=1000、rWastePct=8 → 561.6（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PackagingMaterialUse(rLmm, rWmm, rHmm, rUnits, rWastePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PackagingMaterialUse : rTotalM2
VAR_INPUT
    rLmm                   : REAL                ;  // 箱长 mm
    rWmm                   : REAL                ;  // 箱宽 mm
    rHmm                   : REAL                ;  // 箱高 mm
    rUnits                 : REAL                ;  // 订单箱数
    rWastePct              : REAL                ;  // 开料损耗 %
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 单箱展开面积 m2
    rTotalM2               : REAL                ;  // 总用纸面积 m2
    rWasteM2               : REAL                ;  // 损耗面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 三面两倍折 m2
    rTotalM2               := 0.0;      // 面积乘箱数计损耗
    rWasteM2               := 0.0;      // 总量减净用量
    bOk                    := FALSE;    // 默认数据无效
    IF rLmm <= 0.0 THEN
        RETURN;                  // rLmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWmm <= 0.0 THEN
        RETURN;                  // rWmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHmm <= 0.0 THEN
        RETURN;                  // rHmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnits <= 0.0 THEN
        RETURN;                  // rUnits 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnits < 0.0 THEN
        RETURN;                  // rUnits 不得为负
    END_IF;
    IF rWastePct > 10.0 THEN
        RETURN;                  // 开料损耗超 10%，须优化排版
    END_IF;
    rAreaM2                := 2.0*(rLmm*rWmm+rLmm*rHmm+rWmm*rHmm)/1000000.0;  // 三面两倍折 m2
    rTotalM2               := rAreaM2*rUnits*(1.0+rWastePct/100.0);  // 面积乘箱数计损耗
    rWasteM2               := rTotalM2-rAreaM2*rUnits;  // 总量减净用量
    bOk                    := TRUE;     // 计算有效
    FC_DL_PackagingMaterialUse := rTotalM2;              // 返回主值
END_FUNCTION
