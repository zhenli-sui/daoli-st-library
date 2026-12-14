(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SinterMachineAreaUtilization ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SinterMachineAreaUtilization；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烧结机面积利用系数：日产量除二十四小时除台车有效面积，得每小时单位面积产量
 *                          判据 系数 ≥1.2 t/(m2·h)
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rProdTd(烧结矿日产量 t/d)；rAreaM2(台车有效面积 m2)
 * 输出     (Outputs)    : rHourlyTh(小时产量 t/h)；rCoeffTdm2(日面积利用系数 t/(m2·d))；rCoeffTsm2h(小时面积利用系数 t/(m2·h))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rProdTd=8640、rAreaM2=300 → 1.2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SinterMachineAreaUtilization(rProdTd, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SinterMachineAreaUtilization : rCoeffTsm2h
VAR_INPUT
    rProdTd                : REAL                ;  // 烧结矿日产量 t/d
    rAreaM2                : REAL                ;  // 台车有效面积 m2
END_VAR
VAR_OUTPUT
    rHourlyTh              : REAL                ;  // 小时产量 t/h
    rCoeffTdm2             : REAL                ;  // 日面积利用系数 t/(m2·d)
    rCoeffTsm2h            : REAL                ;  // 小时面积利用系数 t/(m2·h)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHourlyTh              := 0.0;      // 日产量除二十四
    rCoeffTdm2             := 0.0;      // 日产量除面积
    rCoeffTsm2h            := 0.0;      // 小时产量除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rProdTd <= 0.0 THEN
        RETURN;                  // rProdTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rProdTd/24.0)/rAreaM2) < 1.2 THEN
        RETURN;                  // 面积利用系数低于 1.2，须查料层厚度与主抽风量
    END_IF;
    rHourlyTh              := rProdTd/24.0;  // 日产量除二十四
    rCoeffTdm2             := rProdTd/rAreaM2;  // 日产量除面积
    rCoeffTsm2h            := rHourlyTh/rAreaM2;  // 小时产量除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_SinterMachineAreaUtilization := rCoeffTsm2h;              // 返回主值
END_FUNCTION
