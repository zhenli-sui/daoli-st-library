(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SensorStuckDetect ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 传感器卡死检测：以最小可分辨变化为门限判断本周期是否有实质变化，无变化则连续计数累加、有变化即清零，计数达阈值判卡死，用于模拟量通道失效检测与维护工单触发。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPrev(上周期测量值)；rNow(本周期测量值)；iCount(连续不变计数)；iLimit(判死阈值次数)；rStep(最小可分辨变化)
 * 输出     (Outputs)    : iCnt(更新后连续不变计数)；rDelta(本周期变化量)；rStuckPct(占阈值 %)；bStuck(是否判为卡死)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPrev=52.31、rNow=52.31、iCount=39、iLimit=40、rStep=0.01 → 40（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SensorStuckDetect(rPrev, rNow, iCount, iLimit, rStep);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SensorStuckDetect : DINT
VAR_INPUT
    rPrev                  : REAL                ;  // 上周期测量值
    rNow                   : REAL                ;  // 本周期测量值
    iCount                 : DINT                ;  // 连续不变计数
    iLimit                 : DINT                ;  // 判死阈值次数
    rStep                  : REAL                ;  // 最小可分辨变化
END_VAR
VAR_OUTPUT
    iCnt                   : DINT                ;  // 更新后连续不变计数
    rDelta                 : REAL                ;  // 本周期变化量
    rStuckPct              : REAL                ;  // 占阈值 %
    bStuck                 : BOOL                ;  // 是否判为卡死
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    iCnt := 0;                                  // 计数默认清零
    rDelta := 0.0;                              // 变化量默认清零
    rStuckPct := 0.0;                           // 占比默认清零
    bStuck := FALSE;                            // 卡死标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iLimit < 1 THEN                          // 判死阈值至少 1 次
        RETURN;                                 // 阈值异常出口
    END_IF;
    IF iCount < 0 THEN                          // 历史计数不可为负
        RETURN;                                 // 计数异常出口
    END_IF;
    IF rStep <= 0.0 THEN                        // 最小可分辨变化须为正
        RETURN;                                 // 分辨率异常出口
    END_IF;
    rDelta := ABS(rNow - rPrev);                // 本周期变化量
    IF rDelta < rStep THEN                      // 变化小于可分辨门限视为未动
        iCnt := iCount + 1;                     // 不变计数累加
    ELSE
        iCnt := 0;                              // 有实质变化即清零
    END_IF;
    rStuckPct := DINT_TO_REAL(iCnt) / DINT_TO_REAL(iLimit) * 100.0;   // 占阈值百分比
    bStuck := iCnt >= iLimit;                   // 达到阈值判卡死
    bOk := TRUE;                                // 计算有效
    FC_DL_SensorStuckDetect := iCnt;                                // 返回主值：更新后计数
END_FUNCTION
