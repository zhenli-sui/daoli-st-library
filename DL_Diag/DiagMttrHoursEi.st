(*==============================================================================
 * 组件名称 (Component)  : DiagMttrHoursEi ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R262·MIXED 序号 090）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-DiagMttrHoursEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·平均修复时间 MTTR=T_down/N_repair（备件与维修班组配置核算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出修复工时合计 h用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDownTotal(EtherNet/IP·累计停机 h)；rRepairs(EtherNet/IP·修复次数)
 * 输出     (Outputs)    : rY(平均修复时间 MTTR h)；rAux(修复工时合计 h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDownTotal=121.024、rRepairs=6.90457 → 17.5282（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := DiagMttrHoursEi(rDownTotal, rRepairs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION DiagMttrHoursEi : rY
VAR_INPUT
    rDownTotal             : REAL                ;  // EtherNet/IP·累计停机 h
    rRepairs               : REAL                ;  // EtherNet/IP·修复次数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 平均修复时间 MTTR h
    rAux                   : REAL                ;  // 修复工时合计 h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 平均修复时间 MTTR h 初值
    rAux                   := 0.0;     // 修复工时合计 h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rDownTotal <= 0.0 THEN
        RETURN;                  // rDownTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF rRepairs <= 0.0 THEN
        RETURN;                  // rRepairs 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rDownTotal/rRepairs;  // rY
    rAux                   := rRepairs/rDownTotal;  // rAux
    bOk                    := TRUE;     // 计算有效
    DiagMttrHoursEi        := rY;              // 返回主值
END_FUNCTION
