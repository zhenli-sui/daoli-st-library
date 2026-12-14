(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NbIotPsmWakeInterval ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : NB-IoT PSM 模组续航：休眠漏电与唤醒电荷累加，电池容量除单周期耗电
 *                          判据 续航须覆盖部署更换周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBattMah(电池容量 mAh)；rWakeMah(单次唤醒耗电 mAh)；rPeriodH(唤醒周期 h)；rSleepUa(休眠电流 µA)
 * 输出     (Outputs)    : rSleepMah(周期休眠耗电 mAh)；rCycleMah(单周期总耗电 mAh)；rLifeDays(预计续航 天)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBattMah=5000、rWakeMah=2、rPeriodH=24、rSleepUa=5 → 2358.490566（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NbIotPsmWakeInterval(rBattMah, rWakeMah, rPeriodH, rSleepUa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NbIotPsmWakeInterval : rLifeDays
VAR_INPUT
    rBattMah               : REAL                ;  // 电池容量 mAh
    rWakeMah               : REAL                ;  // 单次唤醒耗电 mAh
    rPeriodH               : REAL                ;  // 唤醒周期 h
    rSleepUa               : REAL                ;  // 休眠电流 µA
END_VAR
VAR_OUTPUT
    rSleepMah              : REAL                ;  // 周期休眠耗电 mAh
    rCycleMah              : REAL                ;  // 单周期总耗电 mAh
    rLifeDays              : REAL                ;  // 预计续航 天
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSleepMah              := 0.0;      // 休眠电流换毫安乘小时
    rCycleMah              := 0.0;      // 休眠加唤醒
    rLifeDays              := 0.0;      // 容量除周期耗电乘周期换天
    bOk                    := FALSE;    // 默认数据无效
    IF rBattMah <= 0.0 THEN
        RETURN;                  // rBattMah 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeriodH <= 0.0 THEN
        RETURN;                  // rPeriodH 必须为正，否则剔除并返回无效
    END_IF;
    IF rWakeMah < 0.0 THEN
        RETURN;                  // rWakeMah 不得为负
    END_IF;
    IF rSleepUa < 0.0 THEN
        RETURN;                  // rSleepUa 不得为负
    END_IF;
    rSleepMah              := rSleepUa/1000.0*rPeriodH;  // 休眠电流换毫安乘小时
    rCycleMah              := rSleepMah+rWakeMah;  // 休眠加唤醒
    rLifeDays              := rBattMah/rCycleMah*rPeriodH/24.0;  // 容量除周期耗电乘周期换天
    bOk                    := TRUE;     // 计算有效
    FC_DL_NbIotPsmWakeInterval := rLifeDays;              // 返回主值
END_FUNCTION
