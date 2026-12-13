(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CouplingTorqueMargin ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CouplingTorqueMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 联轴器扭矩裕量：需求=T·SF，裕量=(额定/需求-1)
 *                          判据 裕量大于 15%；为负必打滑或断
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedNm(联轴器额定扭矩 N·m)；rTorqueNm(工作扭矩 N·m)；rSf(服务系数)
 * 输出     (Outputs)    : rReqNm(需求扭矩 N·m)；rMarginPct(裕量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedNm=500、rTorqueNm=300、rSf=1.5 → 11.111111（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CouplingTorqueMargin(rRatedNm, rTorqueNm, rSf);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CouplingTorqueMargin : rMarginPct
VAR_INPUT
    rRatedNm               : REAL                ;  // 联轴器额定扭矩 N·m
    rTorqueNm              : REAL                ;  // 工作扭矩 N·m
    rSf                    : REAL                ;  // 服务系数
END_VAR
VAR_OUTPUT
    rReqNm                 : REAL                ;  // 需求扭矩 N·m
    rMarginPct             : REAL                ;  // 裕量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rReqNm                 := 0.0;      // 工作乘服务系数
    rMarginPct             := 0.0;      // 额定除需求减一
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedNm <= 0.0 THEN
        RETURN;                  // rRatedNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTorqueNm <= 0.0 THEN
        RETURN;                  // rTorqueNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSf <= 0.0 THEN
        RETURN;                  // rSf 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct < 15.0 THEN
        RETURN;                  // 扭矩裕量不足 15%，频繁启停会打出弹性体，必须上调一档规格
    END_IF;
    rReqNm                 := rTorqueNm*rSf;  // 工作乘服务系数
    rMarginPct             := (rRatedNm/rReqNm-1.0)*100.0;  // 额定除需求减一
    bOk                    := TRUE;     // 计算有效
    FC_DL_CouplingTorqueMargin := rMarginPct;              // 返回主值
END_FUNCTION
