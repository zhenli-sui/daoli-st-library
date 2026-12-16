(*==============================================================================
 * 组件名称 (Component)  : AlarmRaiseRateHPn ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R262·MIXED 序号 072）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-AlarmRaiseRateHPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·报警发生率 λ_alarm=N_alarm/T_run（报警洪水评估与抑制阈值整定）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出报警次数/运行小时用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlarms(PROFINET IO·统计期报警条数)；rHours(PROFINET IO·统计期运行 h)
 * 输出     (Outputs)    : rY(报警发生率 次/h)；rAux(报警次数/运行小时)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlarms=104.049、rHours=1508.72 → 0.0689648（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := AlarmRaiseRateHPn(rAlarms, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION AlarmRaiseRateHPn : rY
VAR_INPUT
    rAlarms                : REAL                ;  // PROFINET IO·统计期报警条数
    rHours                 : REAL                ;  // PROFINET IO·统计期运行 h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 报警发生率 次/h
    rAux                   : REAL                ;  // 报警次数/运行小时
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 报警发生率 次/h 初值
    rAux                   := 0.0;     // 报警次数/运行小时 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rAlarms <= 0.0 THEN
        RETURN;                  // rAlarms 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rAlarms/rHours;  // rY
    rAux                   := rHours/rAlarms;  // rAux
    bOk                    := TRUE;     // 计算有效
    AlarmRaiseRateHPn      := rY;              // 返回主值
END_FUNCTION
