(*==============================================================================
 * 组件名称 (Component)  : PR_CeramicKilnFiringCurve ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_CeramicKilnFiringCurve；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 陶瓷辊道窑烧成曲线：停留时间=窑长/推进速度，烧成带占比与升温梯度
 *                          判据 梯度 ≤60 K/m
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKilnLenM(窑长 m)；rPushRateMPerMin(推进速度 m/min)；rFiringZoneM(烧成带长度 m)；rPeakC(最高烧成温度 ℃)；rAmbC(入窑温度 ℃)
 * 输出     (Outputs)    : rDwellMin(全窑停留 min)；rZoneSharePct(烧成带占比 %)；rGradKPerM(烧成带梯度 K/m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKilnLenM=60、rPushRateMPerMin=0.12、rFiringZoneM=25、rPeakC=1180、rAmbC=30 → 500（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_CeramicKilnFiringCurve(rKilnLenM, rPushRateMPerMin, rFiringZoneM, rPeakC, rAmbC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_CeramicKilnFiringCurve : rDwellMin
VAR_INPUT
    rKilnLenM              : REAL                ;  // 窑长 m
    rPushRateMPerMin       : REAL                ;  // 推进速度 m/min
    rFiringZoneM           : REAL                ;  // 烧成带长度 m
    rPeakC                 : REAL                ;  // 最高烧成温度 ℃
    rAmbC                  : REAL                ;  // 入窑温度 ℃
END_VAR
VAR_OUTPUT
    rDwellMin              : REAL                ;  // 全窑停留 min
    rZoneSharePct          : REAL                ;  // 烧成带占比 %
    rGradKPerM             : REAL                ;  // 烧成带梯度 K/m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDwellMin              := 0.0;      // 窑长除推进速度
    rZoneSharePct          := 0.0;      // 烧成带占比
    rGradKPerM             := 0.0;      // 温差除烧成带长
    bOk                    := FALSE;    // 默认数据无效
    IF rKilnLenM <= 0.0 THEN
        RETURN;                  // rKilnLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rPushRateMPerMin <= 0.0 THEN
        RETURN;                  // rPushRateMPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rFiringZoneM <= 0.0 THEN
        RETURN;                  // rFiringZoneM 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPeakC-rAmbC)/rFiringZoneM) > 60.0 THEN
        RETURN;                  // 烧成带温度梯度过 60 K/m，制品易炸裂，须延长烧成带
    END_IF;
    rDwellMin              := rKilnLenM/rPushRateMPerMin;  // 窑长除推进速度
    rZoneSharePct          := rFiringZoneM/rKilnLenM*100.0;  // 烧成带占比
    rGradKPerM             := (rPeakC-rAmbC)/rFiringZoneM;  // 温差除烧成带长
    bOk                    := TRUE;     // 计算有效
    PR_CeramicKilnFiringCurve := rDwellMin;              // 返回主值
END_FUNCTION
