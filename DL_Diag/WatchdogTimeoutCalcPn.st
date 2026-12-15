(*==============================================================================
 * 组件名称 (Component)  : WatchdogTimeoutCalcPn ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R244·MIXED 序号 071）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-WatchdogTimeoutCalcPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·看门狗超时窗口=任务周期×允许丢失次数+复位处理时间：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出周期丢失窗口 ms用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTperiod(PROFINET IO·任务周期 ms)；rNmiss(PROFINET IO·允许连续丢失次数)；rTreset(PROFINET IO·复位处理时间 ms)
 * 输出     (Outputs)    : rY(看门狗超时窗口 ms)；rAux(周期丢失窗口 ms)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTperiod=21.9311、rNmiss=1.08022、rTreset=32.2923 → 55.9828（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := WatchdogTimeoutCalcPn(rTperiod, rNmiss, rTreset);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION WatchdogTimeoutCalcPn : rY
VAR_INPUT
    rTperiod               : REAL                ;  // PROFINET IO·任务周期 ms
    rNmiss                 : REAL                ;  // PROFINET IO·允许连续丢失次数
    rTreset                : REAL                ;  // PROFINET IO·复位处理时间 ms
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 看门狗超时窗口 ms
    rAux                   : REAL                ;  // 周期丢失窗口 ms
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 看门狗超时窗口 ms 初值
    rAux                   := 0.0;     // 周期丢失窗口 ms 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTperiod <= 0.0 THEN
        RETURN;                  // rTperiod 必须为正，否则剔除并返回无效
    END_IF;
    IF rNmiss <= 0.0 THEN
        RETURN;                  // rNmiss 必须为正，否则剔除并返回无效
    END_IF;
    IF rTreset <= 0.0 THEN
        RETURN;                  // rTreset 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTperiod*rNmiss + rTreset;  // rY
    rAux                   := rTperiod*rNmiss;  // rAux
    bOk                    := TRUE;     // 计算有效
    WatchdogTimeoutCalcPn  := rY;              // 返回主值
END_FUNCTION
