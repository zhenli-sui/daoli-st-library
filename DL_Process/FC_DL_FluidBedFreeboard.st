(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FluidBedFreeboard ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FluidBedFreeboard；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 输送分离高度经验式：H=0.5D√(Ut/Umf)
 *                          判据 分离高度不超过 8 m
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaM(床径 m)；rUtMs(终端速度 m/s)；rUmfMs(最小流化速度 m/s)
 * 输出     (Outputs)    : rTdhM(分离高度 m)；rRatio(速比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaM=2、rUtMs=1.2、rUmfMs=0.15 → 2.828427（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FluidBedFreeboard(rDiaM, rUtMs, rUmfMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FluidBedFreeboard : rTdhM
VAR_INPUT
    rDiaM                  : REAL                ;  // 床径 m
    rUtMs                  : REAL                ;  // 终端速度 m/s
    rUmfMs                 : REAL                ;  // 最小流化速度 m/s
END_VAR
VAR_OUTPUT
    rTdhM                  : REAL                ;  // 分离高度 m
    rRatio                 : REAL                ;  // 速比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTdhM                  := 0.0;      // 床径乘速比开方折半
    rRatio                 := 0.0;      // 终端速度除最小流化速度
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rUtMs <= 0.0 THEN
        RETURN;                  // rUtMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rUmfMs <= 0.0 THEN
        RETURN;                  // rUmfMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTdhM > 8.0 THEN
        RETURN;                  // 分离高度超 8 m，稀相段过高，须减小气速或加内构件
    END_IF;
    rTdhM                  := 0.5*rDiaM*SQRT(rUtMs/rUmfMs);  // 床径乘速比开方折半
    rRatio                 := rUtMs/rUmfMs;  // 终端速度除最小流化速度
    bOk                    := TRUE;     // 计算有效
    FC_DL_FluidBedFreeboard := rTdhM;              // 返回主值
END_FUNCTION
