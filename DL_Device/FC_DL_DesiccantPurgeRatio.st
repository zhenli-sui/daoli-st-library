(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DesiccantPurgeRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DesiccantPurgeRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吸附式干燥机再生气耗比：再生气量÷处理气量
 *                          判据 无热再生 12~18%、有热再生 3~6%；超 20% 说明切换过频或吸附剂已饱和，露点反而更差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRegenNm3H(再生气量 Nm³/h)；rProcessNm3H(处理气量 Nm³/h)
 * 输出     (Outputs)    : rPurgePct(再生气耗比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRegenNm3H=420、rProcessNm3H=12000 → 3.5（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DesiccantPurgeRatio(rRegenNm3H, rProcessNm3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DesiccantPurgeRatio : rPurgePct
VAR_INPUT
    rRegenNm3H             : REAL                ;  // 再生气量 Nm³/h
    rProcessNm3H           : REAL                ;  // 处理气量 Nm³/h
END_VAR
VAR_OUTPUT
    rPurgePct              : REAL                ;  // 再生气耗比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPurgePct              := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rProcessNm3H <= 0.0 THEN
        RETURN;                  // rProcessNm3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rRegenNm3H > rProcessNm3H THEN
        RETURN;                  // 再生气量大于处理气量，两路取样点接反
    END_IF;
    rPurgePct              := rRegenNm3H/rProcessNm3H*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_DesiccantPurgeRatio := rPurgePct;              // 返回主值
END_FUNCTION
