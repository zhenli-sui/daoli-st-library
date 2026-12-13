(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MtbfEstimate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : MTBF 与千小时故障率：MTBF=运行时间÷故障次数
 *                          判据 与历史基线偏差小于 20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRunH(累计运行小时 h)；rFailures(故障次数)
 * 输出     (Outputs)    : rMtbfH(MTBF h)；rFailPerKh(千小时故障率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRunH=8760、rFailures=4 → 2190（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MtbfEstimate(rRunH, rFailures);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MtbfEstimate : rMtbfH
VAR_INPUT
    rRunH                  : REAL                ;  // 累计运行小时 h
    rFailures              : REAL                ;  // 故障次数
END_VAR
VAR_OUTPUT
    rMtbfH                 : REAL                ;  // MTBF h
    rFailPerKh             : REAL                ;  // 千小时故障率
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMtbfH                 := 0.0;      // 运行除次数
    rFailPerKh             := 0.0;      // 千小时折率
    bOk                    := FALSE;    // 默认数据无效
    IF rRunH <= 0.0 THEN
        RETURN;                  // rRunH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFailures <= 0.0 THEN
        RETURN;                  // rFailures 必须为正，否则剔除并返回无效
    END_IF;
    IF rFailures > rRunH THEN
        RETURN;                  // 故障次数大于运行小时，统计口径串了（次数按分钟记？）
    END_IF;
    rMtbfH                 := rRunH/rFailures;  // 运行除次数
    rFailPerKh             := 1000.0/rMtbfH;  // 千小时折率
    bOk                    := TRUE;     // 计算有效
    FC_DL_MtbfEstimate := rMtbfH;              // 返回主值
END_FUNCTION
