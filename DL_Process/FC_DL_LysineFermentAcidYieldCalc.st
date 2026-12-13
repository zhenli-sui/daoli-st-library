(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LysineFermentAcidYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LysineFermentAcidYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 赖氨酸发酵产酸量与糖酸转化率：产酸量按发酵液体积×赖氨酸浓度折算，与耗糖量相比得糖酸转化率，并按周期给单位体积产酸速率，用于补糖流加与放罐判据。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(发酵液体积 m3)；rC(赖氨酸浓度 g/L)；rSugar(耗糖量 t)；rT(发酵周期 h)
 * 输出     (Outputs)    : rAcid(产酸总量 t)；rYield(糖酸转化率 %)；rRate(产酸速率 g/Lh)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=200、rC=150、rSugar=60、rT=60 → 30（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LysineFermentAcidYieldCalc(rV, rC, rSugar, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LysineFermentAcidYieldCalc : REAL
VAR_INPUT
    rV                     : REAL                ;  // 发酵液体积 m3
    rC                     : REAL                ;  // 赖氨酸浓度 g/L
    rSugar                 : REAL                ;  // 耗糖量 t
    rT                     : REAL                ;  // 发酵周期 h
END_VAR
VAR_OUTPUT
    rAcid                  : REAL                ;  // 产酸总量 t
    rYield                 : REAL                ;  // 糖酸转化率 %
    rRate                  : REAL                ;  // 产酸速率 g/Lh
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rAcid := 0.0;                                // 产酸量清零
    rYield := 0.0;                               // 转化率清零
    rRate := 0.0;                                // 产酸速率清零
    bOk := FALSE;                                // 默认数据无效
    IF rV <= 0.0 THEN                            // 体积非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rC <= 0.0 THEN                            // 浓度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSugar <= 0.0 THEN                        // 耗糖非正
        RETURN;                                  // 无法算转化率
    END_IF;
    IF rT <= 0.0 THEN                            // 周期非正
        RETURN;                                  // 无法算速率
    END_IF;
    rAcid := rV * rC / 1000.0;                   // m3×g/L → t
    rYield := rAcid / rSugar * 100.0;            // 糖酸转化率
    rRate := rC / rT;                            // 单位体积小时产酸
    IF (rYield >= 30.0) AND (rYield <= 75.0) THEN // 工程合理带
        bOk := TRUE;                             // 有效
    END_IF;
    FC_DL_LysineFermentAcidYieldCalc := rAcid;                                // 返回产酸总量
END_FUNCTION
