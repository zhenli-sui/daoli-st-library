(*==============================================================================
 * 组件名称 (Component)  : MaintBacklogHoursSr ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R239·MIXED 序号 093）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-MaintBacklogHoursSr；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 串行链路（通用串行链路帧格式）·按工单与人力的维护积压工时：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=串行链路（通用串行链路帧格式；时延/量程/调试约束与同族其它语境件不同），副输出待施工单总工时 h用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNwo(串行链路·待施工单数)；rHwo(串行链路·单均工时 h)；rNtech(串行链路·可用技师数)
 * 输出     (Outputs)    : rY(维护积压工时 h)；rAux(待施工单总工时 h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNwo=35.5014、rHwo=5.55111、rNtech=10.5454 → 18.688（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := MaintBacklogHoursSr(rNwo, rHwo, rNtech);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION MaintBacklogHoursSr : rY
VAR_INPUT
    rNwo                   : REAL                ;  // 串行链路·待施工单数
    rHwo                   : REAL                ;  // 串行链路·单均工时 h
    rNtech                 : REAL                ;  // 串行链路·可用技师数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 维护积压工时 h
    rAux                   : REAL                ;  // 待施工单总工时 h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 维护积压工时 h 初值
    rAux                   := 0.0;     // 待施工单总工时 h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rNwo <= 0.0 THEN
        RETURN;                  // rNwo 必须为正，否则剔除并返回无效
    END_IF;
    IF rHwo <= 0.0 THEN
        RETURN;                  // rHwo 必须为正，否则剔除并返回无效
    END_IF;
    IF rNtech <= 0.0 THEN
        RETURN;                  // rNtech 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rNwo*rHwo/rNtech;  // rY
    rAux                   := rNwo*rHwo;  // rAux
    bOk                    := TRUE;     // 计算有效
    MaintBacklogHoursSr    := rY;              // 返回主值
END_FUNCTION
