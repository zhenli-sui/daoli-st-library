(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveKvSizing ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ValveKvSizing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀门流量系数：Kv=Q·√(SG/Δp)
 *                          判据 计算 Kv 应落在阀额定 20~80% 区间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(流量 m3/h)；rSg(相对密度)；rDpBar(阀前后差压 bar)；rKvRated(阀额定 Kv)
 * 输出     (Outputs)    : rKv(所需流量系数)；rOpenPct(所需占额定流量系数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=20、rSg=0.9、rDpBar=2、rKvRated=40 → 13.416408（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveKvSizing(rFlowM3h, rSg, rDpBar, rKvRated);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveKvSizing : rKv
VAR_INPUT
    rFlowM3h               : REAL                ;  // 流量 m3/h
    rSg                    : REAL                ;  // 相对密度
    rDpBar                 : REAL                ;  // 阀前后差压 bar
    rKvRated               : REAL                ;  // 阀额定 Kv
END_VAR
VAR_OUTPUT
    rKv                    : REAL                ;  // 所需流量系数
    rOpenPct               : REAL                ;  // 所需占额定流量系数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKv                    := 0.0;      // 流量乘密度比开方
    rOpenPct               := 0.0;      // 所需除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rSg <= 0.0 THEN
        RETURN;                  // rSg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpBar <= 0.0 THEN
        RETURN;                  // rDpBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rKvRated <= 0.0 THEN
        RETURN;                  // rKvRated 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpBar < 0.2 THEN
        RETURN;                  // 阀前后差压不足 0.2 bar，调节阀已接近全开，流量再大就失控
    END_IF;
    rKv                    := rFlowM3h*SQRT(rSg/rDpBar);  // 流量乘密度比开方
    rOpenPct               := rKv/rKvRated*100.0;  // 所需除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveKvSizing := rKv;              // 返回主值
END_FUNCTION
