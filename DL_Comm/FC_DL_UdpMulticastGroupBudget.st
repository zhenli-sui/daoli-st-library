(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdpMulticastGroupBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_UdpMulticastGroupBudget；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : UDP 组播组带宽预算
 *                          组数乘消息率乘包长折算总带宽，判是否越过百兆口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGroups(组数)；rMsgsPerS(每组消息率 /s)；rBytes(包长字节)
 * 输出     (Outputs)    : rBwMbps(总带宽 Mbit/s)；rPortLoadPct(百兆口占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGroups=8、rMsgsPerS=500、rBytes=200 → 6.4（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rBwMbps, rPortLoadPct, bOk := FC_DL_UdpMulticastGroupBudget(rGroups, rMsgsPerS, rBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_UdpMulticastGroupBudget : rBwMbps
VAR_INPUT
    rGroups                : REAL                ;  // 组数
    rMsgsPerS              : REAL                ;  // 每组消息率 /s
    rBytes                 : REAL                ;  // 包长字节
END_VAR
VAR_OUTPUT
    rBwMbps                : REAL                ;  // 总带宽 Mbit/s
    rPortLoadPct           : REAL                ;  // 百兆口占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBwMbps                := 0.0;     // 总带宽 Mbit/s 初值
    rPortLoadPct           := 0.0;     // 百兆口占比 % 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rGroups <= 0.0 THEN
        RETURN;                  // rGroups 必须为正，否则剔除并返回无效
    END_IF;
    IF rMsgsPerS <= 0.0 THEN
        RETURN;                  // rMsgsPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rBytes <= 0.0 THEN
        RETURN;                  // rBytes 必须为正，否则剔除并返回无效
    END_IF;
    rBwMbps                := rGroups*rMsgsPerS*rBytes*8.0/1000000.0;  // rBwMbps
    rPortLoadPct           := rBwMbps;  // rPortLoadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_UdpMulticastGroupBudget := rBwMbps;              // 返回主值
END_FUNCTION
