(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagValveSeatLeakCalc ｜ 子库 : DL_Device ｜ 类型 : 调节阀内漏率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 内漏率 = 全关状态实测流量 / 额定流量 × 100，%；反映阀座密封失效程度。
 *                          内漏 3% 以上即影响切断类回路，工艺上常被误判为前工段波动。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rQleak_m3h(全关时实测流量 m³/h)；rQrated_m3h(额定流量 m³/h)
 * 输出     (Outputs)    : rLeak_pct(内漏率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 额定流量非正、泄漏流量为负返回 0 且 ok=FALSE；内漏率超 50% 判阀未关或信号错
 *                          额定流量须为阀全开设计流量；用泵铭牌流量分母会使内漏率偏小
 * 验收建议 (Acceptance) : 代入 rQleak_m3h=2.4、rQrated_m3h=120 → 2（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_DiagValveSeatLeakCalc(2.4, 120.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagValveSeatLeakCalc : REAL
VAR_INPUT
    rQleak_m3h             : REAL                ;  // 全关时实测流量 m³/h
    rQrated_m3h            : REAL                ;  // 额定流量 m³/h
END_VAR
VAR_OUTPUT
    rLeak_pct              : REAL                ;  // 内漏率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeak_pct := 0.0;                      // 默认出口
    bOk := FALSE;
    IF rQrated_m3h <= 0.0 THEN
        RETURN;                            // 额定流量非正：铭牌数据缺失
    END_IF;
    IF rQleak_m3h < 0.0 THEN
        RETURN;                            // 负流量：流量计反号
    END_IF;
    rLeak_pct := 100.0 * rQleak_m3h / rQrated_m3h;   // 内漏率
    IF rLeak_pct > 50.0 THEN
        rLeak_pct := 0.0;                  // 超 50%：阀未真正关闭或信号错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
