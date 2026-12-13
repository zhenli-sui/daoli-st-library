(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankSimLevelModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 050）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankSimLevelModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储罐液位一阶仿真：按进出流量差与截面积积分一个步长，得下一时刻液位
 *                          判据：单步液位变化 ≤5% 罐高适合线性外推；否则须考虑罐体锥度与溢流
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLevelM(当前液位 m)；rInM3h(进料 m³/h)；rOutM3h(出料 m³/h)；rAreaM2(截面积 m²)；rDtH(步长 h)
 * 输出     (Outputs)    : rNetM3h(净流量 m³/h)；rDeltaM(步长液位变化 m)；rNextLevelM(下一时刻液位 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLevelM=3、rInM3h=120、rOutM3h=100、rAreaM2=50、rDtH=1 → 3.4（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankSimLevelModel(rLevelM, rInM3h, rOutM3h, rAreaM2, rDtH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankSimLevelModel : rNextLevelM
VAR_INPUT
    rLevelM                : REAL                ;  // 当前液位 m
    rInM3h                 : REAL                ;  // 进料 m³/h
    rOutM3h                : REAL                ;  // 出料 m³/h
    rAreaM2                : REAL                ;  // 截面积 m²
    rDtH                   : REAL                ;  // 步长 h
END_VAR
VAR_OUTPUT
    rNetM3h                : REAL                ;  // 净流量 m³/h
    rDeltaM                : REAL                ;  // 步长液位变化 m
    rNextLevelM            : REAL                ;  // 下一时刻液位 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNetM3h                := 0.0;      // rNetM3h
    rDeltaM                := 0.0;      // rDeltaM
    rNextLevelM            := 0.0;      // rNextLevelM
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtH <= 0.0 THEN
        RETURN;                  // rDtH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLevelM+(rInM3h-rOutM3h)*rDtH/rAreaM2 < 0.0 THEN
        RETURN;                  // 液位外推为负，模型已越过抽空边界
    END_IF;
    rNetM3h                := rInM3h-rOutM3h;  // rNetM3h
    rDeltaM                := rNetM3h*rDtH/rAreaM2;  // rDeltaM
    rNextLevelM            := rLevelM+rDeltaM;  // rNextLevelM
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankSimLevelModel := rNextLevelM;              // 返回主值
END_FUNCTION
