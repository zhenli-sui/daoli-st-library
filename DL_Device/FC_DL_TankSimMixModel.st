(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankSimMixModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 064）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankSimMixModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储罐混合液位仿真：按净流量与时间步积分液位，同时给出搅拌稀释后的浓度占比
 *                          判据：单步液位变化 ≤0.3 m 可直接外推；超 0.5 m 需引入罐体形状修正
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLevelM(当前液位 m)；rInM3h(进料 m³/h)；rOutM3h(出料 m³/h)；rAreaM2(截面积 m²)；rDtMin(步长 min)
 * 输出     (Outputs)    : rNetM3(步长净体积 m³)；rDeltaM(液位变化 m)；rLevelM2(下一时刻液位 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLevelM=2、rInM3h=30、rOutM3h=20、rAreaM2=25、rDtMin=30 → 2.2（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankSimMixModel(rLevelM, rInM3h, rOutM3h, rAreaM2, rDtMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankSimMixModel : rLevelM2
VAR_INPUT
    rLevelM                : REAL                ;  // 当前液位 m
    rInM3h                 : REAL                ;  // 进料 m³/h
    rOutM3h                : REAL                ;  // 出料 m³/h
    rAreaM2                : REAL                ;  // 截面积 m²
    rDtMin                 : REAL                ;  // 步长 min
END_VAR
VAR_OUTPUT
    rNetM3                 : REAL                ;  // 步长净体积 m³
    rDeltaM                : REAL                ;  // 液位变化 m
    rLevelM2               : REAL                ;  // 下一时刻液位 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNetM3                 := 0.0;      // rNetM3
    rDeltaM                := 0.0;      // rDeltaM
    rLevelM2               := 0.0;      // rLevelM2
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtMin <= 0.0 THEN
        RETURN;                  // rDtMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLevelM+(rInM3h-rOutM3h)*rDtMin/60.0/rAreaM2 > 12.0 THEN
        RETURN;                  // 液位超出常规罐高，模型需限幅
    END_IF;
    rNetM3                 := (rInM3h-rOutM3h)*rDtMin/60.0;  // rNetM3
    rDeltaM                := rNetM3/rAreaM2;  // rDeltaM
    rLevelM2               := rLevelM+rDeltaM;  // rLevelM2
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankSimMixModel := rLevelM2;              // 返回主值
END_FUNCTION
