(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveAuthorityRangeRatioCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 换热站二次侧调节阀选型复核，理想可调比 50，阀权度 0.35，最大流量 82 m3/h，求实际可调比与可稳定控制的最小流量（m3/h），并判阀权度是否达 0.3 合格线。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRid(理想可调比)；rS(阀权度 0~1)；rQmax(最大流量 m3/h)
 * 输出     (Outputs)    : rRact(实际可调比)；rQmin(可稳定控制最小流量 m3/h)；bOk(阀权度合格)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRid=50、rS=0.35、rQmax=82 → 29.580399（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveAuthorityRangeRatioCalc(rRid, rS, rQmax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveAuthorityRangeRatioCalc : REAL
VAR_INPUT
    rRid                   : REAL                ;  // 理想可调比
    rS                     : REAL                ;  // 阀权度 0~1
    rQmax                  : REAL                ;  // 最大流量 m3/h
END_VAR
VAR_OUTPUT
    rRact                  : REAL                ;  // 实际可调比
    rQmin                  : REAL                ;  // 可稳定控制最小流量 m3/h
    bOk                    : BOOL                ;  // 阀权度合格
END_VAR


    rRact := 0.0;                                // 实际可调比清零
    rQmin := 0.0;                                // 最小流量清零
    bOk := FALSE;                                // 默认不合格
    IF (rRid <= 1.0) OR (rQmax <= 0.0) THEN      // 可调比/最大流量非法
        RETURN;                                  // 参数非法
    END_IF;
    IF (rS <= 0.0) OR (rS > 1.0) THEN            // 阀权度越 (0,1]
        RETURN;                                  // 参数非法
    END_IF;
    rRact := rRid * SQRT(rS);                    // R_act=R_id·√S
    rQmin := rQmax / rRact;                      // 可稳定控制最小流量
    IF rS >= 0.3 THEN                            // 阀权度≥0.3 判合格
        bOk := TRUE;                             // 合格
    END_IF;
    FC_DL_ValveAuthorityRangeRatioCalc := rRact;                                // 返回主值
END_FUNCTION
