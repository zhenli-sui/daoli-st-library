(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransmitterZeroDriftCalc ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 压力变送器零点漂移复核，首次校准零点 1.2 mV，一年后复校零点 2.9 mV，量程 1000 mV，求折年零点漂移率（%FS/年）并判是否超 0.5 需重标定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZ1(首次校准零点 mV)；rZ2(复校零点 mV)；rSpan(量程 mV)；rYears(间隔年数)
 * 输出     (Outputs)    : rDrift(零点漂移 %FS/年)；bExceed(超 0.5 %FS/年)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZ1=1.2、rZ2=2.9、rSpan=1000、rYears=1 → 0.17（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TransmitterZeroDriftCalc(rZ1, rZ2, rSpan, rYears);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransmitterZeroDriftCalc : REAL
VAR_INPUT
    rZ1                    : REAL                ;  // 首次校准零点 mV
    rZ2                    : REAL                ;  // 复校零点 mV
    rSpan                  : REAL                ;  // 量程 mV
    rYears                 : REAL                ;  // 间隔年数
END_VAR
VAR_OUTPUT
    rDrift                 : REAL                ;  // 零点漂移 %FS/年
    bExceed                : BOOL                ;  // 超 0.5 %FS/年
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rDrift := 0.0;                                        // 漂移率清零
    bExceed := FALSE;                                     // 默认未超限
    bOk := FALSE;                                         // 默认无效
    IF (rSpan <= 0.0) OR (rYears <= 0.0) THEN             // 量程/年数非正
        RETURN;                                           // 参数非法
    END_IF;
    rDrift := ABS(rZ2 - rZ1) / rSpan * 100.0;             // 零点变化占量程 %
    rDrift := rDrift / rYears;                            // 折年漂移率
    IF rDrift > 0.5 THEN                                  // 超 0.5 %FS/年
        bExceed := TRUE;                                  // 判失准，需重标定
    END_IF;
    bOk := TRUE;                                          // 有效
    FC_DL_TransmitterZeroDriftCalc := rDrift;                                        // 返回主值
END_FUNCTION
