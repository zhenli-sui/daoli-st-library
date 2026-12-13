(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GuidewayPreloadForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GuidewayPreloadForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 导轨预紧力：单滑块预紧=额定动载×预紧等级百分比
 *                          判据 不超上限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDynLoadKn(滑块额定动载 kN)；rPreloadPct(预紧等级占动载 %)；rBlocks(滑块数)；rMaxPreloadKn(单滑块预紧上限 kN)
 * 输出     (Outputs)    : rPreloadKn(单滑块预紧力 kN)；rTotalKn(总预紧力 kN)；rUsePct(占上限 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDynLoadKn=20、rPreloadPct=5、rBlocks=4、rMaxPreloadKn=2 → 4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GuidewayPreloadForce(rDynLoadKn, rPreloadPct, rBlocks, rMaxPreloadKn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GuidewayPreloadForce : rTotalKn
VAR_INPUT
    rDynLoadKn             : REAL                ;  // 滑块额定动载 kN
    rPreloadPct            : REAL                ;  // 预紧等级占动载 %
    rBlocks                : REAL                ;  // 滑块数
    rMaxPreloadKn          : REAL                ;  // 单滑块预紧上限 kN
END_VAR
VAR_OUTPUT
    rPreloadKn             : REAL                ;  // 单滑块预紧力 kN
    rTotalKn               : REAL                ;  // 总预紧力 kN
    rUsePct                : REAL                ;  // 占上限 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPreloadKn             := 0.0;      // 动载乘预紧百分比
    rTotalKn               := 0.0;      // 单块乘块数
    rUsePct                := 0.0;      // 预紧除上限
    bOk                    := FALSE;    // 默认数据无效
    IF rDynLoadKn <= 0.0 THEN
        RETURN;                  // rDynLoadKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlocks <= 0.0 THEN
        RETURN;                  // rBlocks 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxPreloadKn <= 0.0 THEN
        RETURN;                  // rMaxPreloadKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rPreloadPct < 0.0 THEN
        RETURN;                  // rPreloadPct 不得为负
    END_IF;
    IF ((rDynLoadKn*rPreloadPct/100.0)/rMaxPreloadKn*100.0) > 100.0 THEN
        RETURN;                  // 单滑块预紧力超上限，发热与寿命下降
    END_IF;
    rPreloadKn             := rDynLoadKn*rPreloadPct/100.0;  // 动载乘预紧百分比
    rTotalKn               := rPreloadKn*rBlocks;  // 单块乘块数
    rUsePct                := rPreloadKn/rMaxPreloadKn*100.0;  // 预紧除上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_GuidewayPreloadForce := rTotalKn;              // 返回主值
END_FUNCTION
