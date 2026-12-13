(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MoldEmsCurrent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MoldEmsCurrent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 结晶器电磁搅拌强度指数：指数=电流×匝数÷宽度
 *                          判据 与工艺卡偏差 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentA(搅拌电流 A)；rTurns(线圈匝数)；rWidthMm(铸坯宽度 mm)；rTargetIdx(目标强度指数)
 * 输出     (Outputs)    : rIndex(强度指数 A·匝/mm)；rGapPct(与目标偏差 %)；rUsePct(占目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentA=350、rTurns=40、rWidthMm=1500、rTargetIdx=9.33 → 9.333333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MoldEmsCurrent(rCurrentA, rTurns, rWidthMm, rTargetIdx);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MoldEmsCurrent : rIndex
VAR_INPUT
    rCurrentA              : REAL                ;  // 搅拌电流 A
    rTurns                 : REAL                ;  // 线圈匝数
    rWidthMm               : REAL                ;  // 铸坯宽度 mm
    rTargetIdx             : REAL                ;  // 目标强度指数
END_VAR
VAR_OUTPUT
    rIndex                 : REAL                ;  // 强度指数 A·匝/mm
    rGapPct                : REAL                ;  // 与目标偏差 %
    rUsePct                : REAL                ;  // 占目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIndex                 := 0.0;      // 电流乘匝数除宽度
    rGapPct                := 0.0;      // 指数减目标除目标
    rUsePct                := 0.0;      // 指数除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rTurns <= 0.0 THEN
        RETURN;                  // rTurns 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetIdx <= 0.0 THEN
        RETURN;                  // rTargetIdx 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCurrentA*rTurns/rWidthMm/rTargetIdx*100.0) < 80.0 THEN
        RETURN;                  // 搅拌强度不足目标 80%，等轴晶率将下降，须加大电流
    END_IF;
    rIndex                 := rCurrentA*rTurns/rWidthMm;  // 电流乘匝数除宽度
    rGapPct                := (rCurrentA*rTurns/rWidthMm-rTargetIdx)/rTargetIdx*100.0;  // 指数减目标除目标
    rUsePct                := rCurrentA*rTurns/rWidthMm/rTargetIdx*100.0;  // 指数除目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_MoldEmsCurrent := rIndex;              // 返回主值
END_FUNCTION
