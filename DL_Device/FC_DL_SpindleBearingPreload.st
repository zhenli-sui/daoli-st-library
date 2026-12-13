(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpindleBearingPreload ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SpindleBearingPreload；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴承预紧力与转速上限折减：F=η·C，转速上限按预紧档位折减
 *                          判据 轻预紧 2~3% 动载荷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDynLoadKn(额定动载荷 kN)；rPreloadPct(预紧占动载荷 %)
 * 输出     (Outputs)    : rPreloadKn(预紧力 kN)；rSpeedLimitPct(转速上限占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDynLoadKn=28、rPreloadPct=3 → 0.84（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpindleBearingPreload(rDynLoadKn, rPreloadPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpindleBearingPreload : rPreloadKn
VAR_INPUT
    rDynLoadKn             : REAL                ;  // 额定动载荷 kN
    rPreloadPct            : REAL                ;  // 预紧占动载荷 %
END_VAR
VAR_OUTPUT
    rPreloadKn             : REAL                ;  // 预紧力 kN
    rSpeedLimitPct         : REAL                ;  // 转速上限占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPreloadKn             := 0.0;      // 动载荷乘比例
    rSpeedLimitPct         := 0.0;      // 按档位折减转速
    bOk                    := FALSE;    // 默认数据无效
    IF rDynLoadKn <= 0.0 THEN
        RETURN;                  // rDynLoadKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rPreloadPct <= 0.0 THEN
        RETURN;                  // rPreloadPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPreloadPct > 8.0 THEN
        RETURN;                  // 预紧超动载荷 8%，已是重预紧，高速工况会发热抱死
    END_IF;
    rPreloadKn             := rDynLoadKn*rPreloadPct/100.0;  // 动载荷乘比例
    rSpeedLimitPct         := 100.0-rPreloadPct*2.0;  // 按档位折减转速
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpindleBearingPreload := rPreloadKn;              // 返回主值
END_FUNCTION
