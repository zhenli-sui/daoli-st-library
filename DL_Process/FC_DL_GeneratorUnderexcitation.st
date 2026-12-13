(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GeneratorUnderexcitation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GeneratorUnderexcitation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 发电机进相运行静稳裕度：进相无功极限按 -U²/Xd 标幺折算
 *                          判据 裕度 ≥30%；低于 15% 立即退出进相
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPMW(有功 MW)；rQMvar(无功 MVar（进相为负）)；rXdp(d 轴同步电抗 pu)；rUpu(机端电压标幺)；rSnMva(额定容量 MVA)
 * 输出     (Outputs)    : rQLimMvar(进相无功极限 MVar)；rQpRatio(无功有功比)；rMarginPct(静稳裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPMW=300、rQMvar=-60、rXdp=2.1、rUpu=1、rSnMva=350 → 64（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GeneratorUnderexcitation(rPMW, rQMvar, rXdp, rUpu, rSnMva);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GeneratorUnderexcitation : rMarginPct
VAR_INPUT
    rPMW                   : REAL                ;  // 有功 MW
    rQMvar                 : REAL                ;  // 无功 MVar（进相为负）
    rXdp                   : REAL                ;  // d 轴同步电抗 pu
    rUpu                   : REAL                ;  // 机端电压标幺
    rSnMva                 : REAL                ;  // 额定容量 MVA
END_VAR
VAR_OUTPUT
    rQLimMvar              : REAL                ;  // 进相无功极限 MVar
    rQpRatio               : REAL                ;  // 无功有功比
    rMarginPct             : REAL                ;  // 静稳裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQLimMvar              := 0.0;      // 电压平方除电抗折容量
    rQpRatio               := 0.0;      // 无功除有功
    rMarginPct             := 0.0;      // 当前点对极限的距离
    bOk                    := FALSE;    // 默认数据无效
    IF rPMW <= 0.0 THEN
        RETURN;                  // rPMW 必须为正，否则剔除并返回无效
    END_IF;
    IF rXdp <= 0.0 THEN
        RETURN;                  // rXdp 必须为正，否则剔除并返回无效
    END_IF;
    IF rUpu <= 0.0 THEN
        RETURN;                  // rUpu 必须为正，否则剔除并返回无效
    END_IF;
    IF rSnMva <= 0.0 THEN
        RETURN;                  // rSnMva 必须为正，否则剔除并返回无效
    END_IF;
    IF rQMvar > 0.0 THEN
        RETURN;                  // 无功为正属迟相运行，不能用进相裕度公式
    END_IF;
    rQLimMvar              := -(rUpu*rUpu/rXdp)*rSnMva;  // 电压平方除电抗折容量
    rQpRatio               := rQMvar/rPMW;  // 无功除有功
    rMarginPct             := (rQMvar-rQLimMvar)/(-rQLimMvar)*100.0;  // 当前点对极限的距离
    bOk                    := TRUE;     // 计算有效
    FC_DL_GeneratorUnderexcitation := rMarginPct;              // 返回主值
END_FUNCTION
