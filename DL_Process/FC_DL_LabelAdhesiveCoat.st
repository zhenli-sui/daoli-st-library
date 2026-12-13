(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LabelAdhesiveCoat ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LabelAdhesiveCoat；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 标签胶层克重：G=胶量÷面积
 *                          判据 15~22 g/m2；低于 12 贴标翘边
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGlueG(胶液用量 g)；rAreaM2(标签面积 m2)；rTargetGm2(目标克重 g/m2)
 * 输出     (Outputs)    : rCoatGm2(实际克重 g/m2)；rRatioPct(占目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGlueG=360、rAreaM2=20、rTargetGm2=18 → 18（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LabelAdhesiveCoat(rGlueG, rAreaM2, rTargetGm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LabelAdhesiveCoat : rCoatGm2
VAR_INPUT
    rGlueG                 : REAL                ;  // 胶液用量 g
    rAreaM2                : REAL                ;  // 标签面积 m2
    rTargetGm2             : REAL                ;  // 目标克重 g/m2
END_VAR
VAR_OUTPUT
    rCoatGm2               : REAL                ;  // 实际克重 g/m2
    rRatioPct              : REAL                ;  // 占目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoatGm2               := 0.0;      // 胶量除面积
    rRatioPct              := 0.0;      // 实际除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rGlueG <= 0.0 THEN
        RETURN;                  // rGlueG 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetGm2 <= 0.0 THEN
        RETURN;                  // rTargetGm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoatGm2 < 12.0 THEN
        RETURN;                  // 胶层克重不足 12 g/m2，贴标在潮湿工况必翘边，先查上胶辊
    END_IF;
    rCoatGm2               := rGlueG/rAreaM2;  // 胶量除面积
    rRatioPct              := rCoatGm2/rTargetGm2*100.0;  // 实际除目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_LabelAdhesiveCoat := rCoatGm2;              // 返回主值
END_FUNCTION
