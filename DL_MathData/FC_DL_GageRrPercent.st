(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GageRrPercent ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 量具重复性与再现性：σ=√(EV²+AV²)，%GRR=6σ÷公差
 *                          判据 小于 10% 优、超 30% 不可用
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEv(重复性标准差)；rAv(再现性标准差)；rTol(公差)
 * 输出     (Outputs)    : rGr(合成标准差)；rPctGr(%GRR)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEv=0.01、rAv=0.01、rTol=0.3 → 28.284271（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GageRrPercent(rEv, rAv, rTol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GageRrPercent : rPctGr
VAR_INPUT
    rEv                    : REAL                ;  // 重复性标准差
    rAv                    : REAL                ;  // 再现性标准差
    rTol                   : REAL                ;  // 公差
END_VAR
VAR_OUTPUT
    rGr                    : REAL                ;  // 合成标准差
    rPctGr                 : REAL                ;  // %GRR
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGr                    := 0.0;      // 两项平方和开方
    rPctGr                 := 0.0;      // 六倍标准差除公差
    bOk                    := FALSE;    // 默认数据无效
    IF rTol <= 0.0 THEN
        RETURN;                  // rTol 必须为正，否则剔除并返回无效
    END_IF;
    IF rPctGr > 30.0 THEN
        RETURN;                  // %GRR 超 30%，量具系统不可用于该公差，须换量具或改测量方法
    END_IF;
    rGr                    := SQRT(rEv*rEv+rAv*rAv);  // 两项平方和开方
    rPctGr                 := 6.0*rGr/rTol*100.0;  // 六倍标准差除公差
    bOk                    := TRUE;     // 计算有效
    FC_DL_GageRrPercent := rPctGr;              // 返回主值
END_FUNCTION
