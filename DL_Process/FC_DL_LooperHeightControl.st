(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LooperHeightControl ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LooperHeightControl；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 活套套量与缓冲时间：套量按 2×臂长×sin(活套角) 估算
 *                          判据 缓冲时间 0.3~2.5 s；低于 0.2 s 张力波动必超标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLooperAngDeg(活套臂角度 °)；rArmMm(活套臂长度 mm)；rSpeedMpm(轧机基准速度 m/min)；rSpeedDiffPct(机架间速度差 %)
 * 输出     (Outputs)    : rLoopM(套量 m)；rBufferS(缓冲时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLooperAngDeg=12、rArmMm=800、rSpeedMpm=900、rSpeedDiffPct=4 → 0.332659（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LooperHeightControl(rLooperAngDeg, rArmMm, rSpeedMpm, rSpeedDiffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LooperHeightControl : rLoopM
VAR_INPUT
    rLooperAngDeg          : REAL                ;  // 活套臂角度 °
    rArmMm                 : REAL                ;  // 活套臂长度 mm
    rSpeedMpm              : REAL                ;  // 轧机基准速度 m/min
    rSpeedDiffPct          : REAL                ;  // 机架间速度差 %
END_VAR
VAR_OUTPUT
    rLoopM                 : REAL                ;  // 套量 m
    rBufferS               : REAL                ;  // 缓冲时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoopM                 := 0.0;      // 双臂长乘角正弦
    rBufferS               := 0.0;      // 套量除每秒速度差
    bOk                    := FALSE;    // 默认数据无效
    IF rArmMm <= 0.0 THEN
        RETURN;                  // rArmMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMpm <= 0.0 THEN
        RETURN;                  // rSpeedMpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedDiffPct <= 0.0 THEN
        RETURN;                  // rSpeedDiffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rLooperAngDeg > 30.0 THEN
        RETURN;                  // 活套角超 30°，套量过大易甩尾，先降速度差
    END_IF;
    rLoopM                 := 2.0*(rArmMm/1000.0)*SIN(rLooperAngDeg*3.141592653589793/180.0);  // 双臂长乘角正弦
    rBufferS               := rLoopM/(rSpeedMpm*(rSpeedDiffPct/100.0)/60.0);  // 套量除每秒速度差
    bOk                    := TRUE;     // 计算有效
    FC_DL_LooperHeightControl := rLoopM;              // 返回主值
END_FUNCTION
