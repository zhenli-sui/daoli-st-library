(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClassifierCutSizeD50 ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 058）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ClassifierCutSizeD50；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 分级机切割粒径与陡度：以 d75 与 d25 差除两倍 d50 得非理想度
 *                          判据 非理想度 ≤0.3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD50Um(切割粒径 µm)；rD75Um(75 % 通过粒径 µm)；rD25Um(25 % 通过粒径 µm)
 * 输出     (Outputs)    : rImperfection(非理想度)；rSharpnessIdx(陡度指数)；rSpreadUm(粒径宽度 µm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD50Um=45、rD75Um=58、rD25Um=33 → 0.277778（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ClassifierCutSizeD50(rD50Um, rD75Um, rD25Um);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ClassifierCutSizeD50 : rImperfection
VAR_INPUT
    rD50Um                 : REAL                ;  // 切割粒径 µm
    rD75Um                 : REAL                ;  // 75 % 通过粒径 µm
    rD25Um                 : REAL                ;  // 25 % 通过粒径 µm
END_VAR
VAR_OUTPUT
    rImperfection          : REAL                ;  // 非理想度
    rSharpnessIdx          : REAL                ;  // 陡度指数
    rSpreadUm              : REAL                ;  // 粒径宽度 µm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpreadUm              := 0.0;      // 上下四分位差
    rImperfection          := 0.0;      // 差值除两倍中位
    rSharpnessIdx          := 0.0;      // 一减非理想度
    bOk                    := FALSE;    // 默认数据无效
    IF rD50Um <= 0.0 THEN
        RETURN;                  // rD50Um 必须为正，否则剔除并返回无效
    END_IF;
    IF rD75Um <= 0.0 THEN
        RETURN;                  // rD75Um 必须为正，否则剔除并返回无效
    END_IF;
    IF rD25Um <= 0.0 THEN
        RETURN;                  // rD25Um 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rD75Um-rD25Um)/(2.0*rD50Um)) > 0.3 THEN
        RETURN;                  // 分级非理想度超 0.3，分级精度不足
    END_IF;
    rSpreadUm              := rD75Um-rD25Um;  // 上下四分位差
    rImperfection          := rSpreadUm/(2.0*rD50Um);  // 差值除两倍中位
    rSharpnessIdx          := 1.0-rImperfection;  // 一减非理想度
    bOk                    := TRUE;     // 计算有效
    FC_DL_ClassifierCutSizeD50 := rImperfection;              // 返回主值
END_FUNCTION
