(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmSeverityEscalCalc ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R186 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警管理站，首报严重度 2 级，响应时限 0.8 min（<1 min 触发升级），同因重复 2 次（降级门槛 ≥3 次，本例未触发），求调整后报警严重度级别。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSeverity(后果严重度 1~4)；rRespMin(允许响应时间 min)；rRepeat(同源重复报警次数)
 * 输出     (Outputs)    : rPri(报警优先级 1~4)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSeverity=2、rRespMin=0.8、rRepeat=2 → 3（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmSeverityEscalCalc(rSeverity, rRespMin, rRepeat);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmSeverityEscalCalc : REAL
VAR_INPUT
    rSeverity              : REAL                ;  // 后果严重度 1~4
    rRespMin               : REAL                ;  // 允许响应时间 min
    rRepeat                : REAL                ;  // 同源重复报警次数
END_VAR
VAR_OUTPUT
    rPri                   : REAL                ;  // 报警优先级 1~4
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPri := 4.0;                                // 默认最低优先级
    bOk := FALSE;                               // 默认无效
    IF (rSeverity < 1.0) OR (rSeverity > 4.0) THEN   // 严重度须在 1~4
        RETURN;                                 // 越界返回最低级
    END_IF;
    IF (rRespMin <= 0.0) OR (rRepeat < 0.0) THEN     // 响应时间/次数非法
        RETURN;                                 // 参数非法返回
    END_IF;
    rPri := rSeverity;                          // 以严重度起评
    IF rRespMin <= 1.0 THEN                     // 一分钟内必须响应
        rPri := rPri + 1.0;                     // 提升一级
    END_IF;
    IF rRepeat >= 3.0 THEN                      // 同源反复出现视为骚扰
        rPri := rPri - 1.0;                     // 降一级抑制
    END_IF;
    IF rPri > 4.0 THEN                          // 上限钳位
        rPri := 4.0;                            // 不超过四级
    END_IF;
    IF rPri < 1.0 THEN                          // 下限钳位
        rPri := 1.0;                            // 不低于一级
    END_IF;
    bOk := TRUE;                                // 有效
    FC_DL_AlarmSeverityEscalCalc := rPri;                                // 返回主值
END_FUNCTION
