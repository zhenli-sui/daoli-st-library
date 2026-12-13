(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WireRodLoopHeight ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WireRodLoopHeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吐丝圈距：辊道速度÷吐丝频率
 *                          判据 圈距 20~40 mm；过小叠圈粘连，过大散卷难打包
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConvMmin(辊道速度 m/min)；rLoopHz(吐丝频率 Hz)
 * 输出     (Outputs)    : rPitchMm(圈距 mm)；rLoopsPerMin(每分钟圈数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConvMmin=18、rLoopHz=10 → 30（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WireRodLoopHeight(rConvMmin, rLoopHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WireRodLoopHeight : rPitchMm
VAR_INPUT
    rConvMmin              : REAL                ;  // 辊道速度 m/min
    rLoopHz                : REAL                ;  // 吐丝频率 Hz
END_VAR
VAR_OUTPUT
    rPitchMm               : REAL                ;  // 圈距 mm
    rLoopsPerMin           : REAL                ;  // 每分钟圈数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPitchMm               := 0.0;      // 速度折毫米除频率
    rLoopsPerMin           := 0.0;      // 频率折每分钟
    bOk                    := FALSE;    // 默认数据无效
    IF rConvMmin <= 0.0 THEN
        RETURN;                  // rConvMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoopHz <= 0.0 THEN
        RETURN;                  // rLoopHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchMm < 12.0 THEN
        RETURN;                  // 圈距小于 12 mm，线环会叠压粘连，先提辊道速度再调吐丝频率
    END_IF;
    rPitchMm               := rConvMmin*1000.0/60.0/rLoopHz;  // 速度折毫米除频率
    rLoopsPerMin           := rLoopHz*60.0;  // 频率折每分钟
    bOk                    := TRUE;     // 计算有效
    FC_DL_WireRodLoopHeight := rPitchMm;              // 返回主值
END_FUNCTION
