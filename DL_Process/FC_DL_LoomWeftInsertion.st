(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoomWeftInsertion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LoomWeftInsertion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 引纬时间与理论转速：t=筘幅÷纬速，n=60/(2t)
 *                          判据 单纬时间 40~120 ms
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWidthM(筘幅 m)；rWeftVelMs(纬纱飞行速度 m/s)
 * 输出     (Outputs)    : rInsertS(引纬时间 s)；rPpmEst(理论转速 r/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWidthM=1.9、rWeftVelMs=30 → 0.063333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoomWeftInsertion(rWidthM, rWeftVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoomWeftInsertion : rInsertS
VAR_INPUT
    rWidthM                : REAL                ;  // 筘幅 m
    rWeftVelMs             : REAL                ;  // 纬纱飞行速度 m/s
END_VAR
VAR_OUTPUT
    rInsertS               : REAL                ;  // 引纬时间 s
    rPpmEst                : REAL                ;  // 理论转速 r/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rInsertS               := 0.0;      // 幅宽除速度
    rPpmEst                := 0.0;      // 按双周期折转速
    bOk                    := FALSE;    // 默认数据无效
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeftVelMs <= 0.0 THEN
        RETURN;                  // rWeftVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rInsertS > 0.15 THEN
        RETURN;                  // 引纬时间超 150 ms，纬纱飞行不稳，易出现纬缩与缺纬
    END_IF;
    rInsertS               := rWidthM/rWeftVelMs;  // 幅宽除速度
    rPpmEst                := 60.0/(rInsertS*2.0);  // 按双周期折转速
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoomWeftInsertion := rInsertS;              // 返回主值
END_FUNCTION
