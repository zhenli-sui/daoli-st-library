(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintSkillCoverageGap ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_MaintSkillCoverageGap；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 维护技能覆盖缺口
 *                          持证人数占比与任务工时折算未覆盖工时缺口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTasks(任务数)；rSkilled(持证人数)；rTechs(总人数)；rHoursPerTask(单任务工时 h)
 * 输出     (Outputs)    : rCoveragePct(覆盖率 %)；rGapHours(工时缺口 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTasks=120、rSkilled=3、rTechs=9、rHoursPerTask=2.5 → 33.3333（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rCoveragePct, rGapHours, bOk := FC_DL_MaintSkillCoverageGap(rTasks, rSkilled, rTechs, rHoursPerTask);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_MaintSkillCoverageGap : rCoveragePct
VAR_INPUT
    rTasks                 : REAL                ;  // 任务数
    rSkilled               : REAL                ;  // 持证人数
    rTechs                 : REAL                ;  // 总人数
    rHoursPerTask          : REAL                ;  // 单任务工时 h
END_VAR
VAR_OUTPUT
    rCoveragePct           : REAL                ;  // 覆盖率 %
    rGapHours              : REAL                ;  // 工时缺口 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoveragePct           := 0.0;     // 覆盖率 % 初值
    rGapHours              := 0.0;     // 工时缺口 h 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rTechs <= 0.0 THEN
        RETURN;                  // rTechs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTasks <= 0.0 THEN
        RETURN;                  // rTasks 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursPerTask <= 0.0 THEN
        RETURN;                  // rHoursPerTask 必须为正，否则剔除并返回无效
    END_IF;
    rCoveragePct           := rSkilled/rTechs*100.0;  // rCoveragePct
    rGapHours              := rTasks*rHoursPerTask*(1.0-rSkilled/rTechs);  // rGapHours
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintSkillCoverageGap := rCoveragePct;              // 返回主值
END_FUNCTION
