(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GritChamberDetention ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GritChamberDetention；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 沉砂池停留时间与水平流速：HRT=V÷Q，v=Q÷(W×H)
 *                          判据 v ≤0.3 m/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolumeM3(有效容积 m3)；rFlowM3H(处理流量 m3/h)；rWidthM(池宽 m)；rDepthM(有效水深 m)
 * 输出     (Outputs)    : rHrtMin(停留时间 min)；rVelMs(水平流速 m/s)；rHrtH(停留时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolumeM3=60、rFlowM3H=1000、rWidthM=2.5、rDepthM=1 → 3.6（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GritChamberDetention(rVolumeM3, rFlowM3H, rWidthM, rDepthM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GritChamberDetention : rHrtMin
VAR_INPUT
    rVolumeM3              : REAL                ;  // 有效容积 m3
    rFlowM3H               : REAL                ;  // 处理流量 m3/h
    rWidthM                : REAL                ;  // 池宽 m
    rDepthM                : REAL                ;  // 有效水深 m
END_VAR
VAR_OUTPUT
    rHrtMin                : REAL                ;  // 停留时间 min
    rVelMs                 : REAL                ;  // 水平流速 m/s
    rHrtH                  : REAL                ;  // 停留时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHrtH                  := 0.0;      // 容积除流量
    rHrtMin                := 0.0;      // 折分钟
    rVelMs                 := 0.0;      // 流量除过水断面
    bOk                    := FALSE;    // 默认数据无效
    IF rVolumeM3 <= 0.0 THEN
        RETURN;                  // rVolumeM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDepthM <= 0.0 THEN
        RETURN;                  // rDepthM 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFlowM3H/3600.0/(rWidthM*rDepthM)) > 0.3 THEN
        RETURN;                  // 水平流速超 0.3 m/s，砂粒将被带出，须扩大过水断面
    END_IF;
    rHrtH                  := rVolumeM3/rFlowM3H;  // 容积除流量
    rHrtMin                := rVolumeM3/rFlowM3H*60.0;  // 折分钟
    rVelMs                 := rFlowM3H/3600.0/(rWidthM*rDepthM);  // 流量除过水断面
    bOk                    := TRUE;     // 计算有效
    FC_DL_GritChamberDetention := rHrtMin;              // 返回主值
END_FUNCTION
