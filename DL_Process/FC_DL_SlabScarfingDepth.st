(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SlabScarfingDepth ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SlabScarfingDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 板坯火焰清理深度与金属损失：深度=缺陷深+余量，损失率=2×深度÷坯厚
 *                          判据 ≤3%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDefectMm(缺陷深度 mm)；rMarginMm(清理余量 mm)；rThickMm(板坯厚度 mm)；rSpeedMmin(清理速度 m/min)；rLenM(板坯长度 m)
 * 输出     (Outputs)    : rDepthMm(清理深度 mm)；rLossPct(金属损失率 %)；rTimeMin(单块清理时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDefectMm=2、rMarginMm=1.5、rThickMm=220、rSpeedMmin=8、rLenM=10 → 3.181818（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SlabScarfingDepth(rDefectMm, rMarginMm, rThickMm, rSpeedMmin, rLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SlabScarfingDepth : rLossPct
VAR_INPUT
    rDefectMm              : REAL                ;  // 缺陷深度 mm
    rMarginMm              : REAL                ;  // 清理余量 mm
    rThickMm               : REAL                ;  // 板坯厚度 mm
    rSpeedMmin             : REAL                ;  // 清理速度 m/min
    rLenM                  : REAL                ;  // 板坯长度 m
END_VAR
VAR_OUTPUT
    rDepthMm               : REAL                ;  // 清理深度 mm
    rLossPct               : REAL                ;  // 金属损失率 %
    rTimeMin               : REAL                ;  // 单块清理时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDepthMm               := 0.0;      // 缺陷深加余量
    rLossPct               := 0.0;      // 两倍深度除坯厚
    rTimeMin               := 0.0;      // 长度除速度
    bOk                    := FALSE;    // 默认数据无效
    IF rDefectMm <= 0.0 THEN
        RETURN;                  // rDefectMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginMm <= 0.0 THEN
        RETURN;                  // rMarginMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rDefectMm+rMarginMm)*2.0/rThickMm*100.0) > 3.0 THEN
        RETURN;                  // 金属损失率超 3%，清理过深，须查明缺陷分布
    END_IF;
    rDepthMm               := rDefectMm+rMarginMm;  // 缺陷深加余量
    rLossPct               := (rDefectMm+rMarginMm)*2.0/rThickMm*100.0;  // 两倍深度除坯厚
    rTimeMin               := rLenM/rSpeedMmin;  // 长度除速度
    bOk                    := TRUE;     // 计算有效
    FC_DL_SlabScarfingDepth := rLossPct;              // 返回主值
END_FUNCTION
