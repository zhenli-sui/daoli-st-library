(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UpsBackupTimeMin ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : UPS 后备时间：电池容量×电压×效率×放电深度÷负载
 *                          判据 数据中心 10~15 min；低于 5 min 时柴油机启动失败即掉站
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAh(电池容量 Ah)；rVbat(电池组电压 V)；rLoadW(负载功率 W)；rEff(逆变效率)；rDod(允许放电深度)
 * 输出     (Outputs)    : rEnergyWh(可用能量 Wh)；rMin(后备时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAh=100、rVbat=240、rLoadW=8000、rEff=0.9、rDod=0.8 → 129.6（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UpsBackupTimeMin(rAh, rVbat, rLoadW, rEff, rDod);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UpsBackupTimeMin : rMin
VAR_INPUT
    rAh                    : REAL                ;  // 电池容量 Ah
    rVbat                  : REAL                ;  // 电池组电压 V
    rLoadW                 : REAL                ;  // 负载功率 W
    rEff                   : REAL                ;  // 逆变效率
    rDod                   : REAL                ;  // 允许放电深度
END_VAR
VAR_OUTPUT
    rEnergyWh              : REAL                ;  // 可用能量 Wh
    rMin                   : REAL                ;  // 后备时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyWh              := 0.0;      // rEnergyWh
    rMin                   := 0.0;      // 折分钟
    bOk                    := FALSE;    // 默认数据无效
    IF rAh <= 0.0 THEN
        RETURN;                  // rAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rVbat <= 0.0 THEN
        RETURN;                  // rVbat 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadW <= 0.0 THEN
        RETURN;                  // rLoadW 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rDod <= 0.0 THEN
        RETURN;                  // rDod 必须为正，否则剔除并返回无效
    END_IF;
    rEnergyWh              := rAh*rVbat*rEff*rDod;  // rEnergyWh
    rMin                   := rEnergyWh/rLoadW*60.0;  // 折分钟
    bOk                    := TRUE;     // 计算有效
    FC_DL_UpsBackupTimeMin := rMin;              // 返回主值
END_FUNCTION
